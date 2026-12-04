class Campagne < ApplicationRecord
  PERSONNALISATION = %w[plan_de_la_ville autopositionnement questionnaire_sante redaction].freeze

  acts_as_paranoid

  has_many :situations_configurations, -> { order(position: :asc) }, dependent: :destroy
  has_many :evaluations, dependent: :destroy
  has_many :campagne_compte_autorisations, dependent: :destroy
  belongs_to :compte
  belongs_to :parcours_type, optional: true

  validates :type_programme, presence: true, on: :create
  validates :parcours_type, presence: true, on: :create
  validates :libelle, presence: true
  validates :code, presence: true, format: { with: /\A[A-Z0-9]+\z/ },
                   uniqueness: { case_sensitive: false, conditions: -> { with_deleted } }
  validates_associated :situations_configurations
  validate :libelle_unique_pour_structure
  delegate :structure_code_postal, :structure, to: :compte
  delegate :opco_financeur, to: :structure
  delegate :evapro_generique?, :evapro_opco?, to: :parcours_type
  auto_strip_attributes :libelle, :code, squish: true
  accepts_nested_attributes_for :situations_configurations, allow_destroy: true

  before_validation :genere_code_unique
  before_create :initialise_situations, if: :parcours_type_id
  attr_accessor :options_personnalisation, :type_programme

  scope :de_la_structure, lambda { |structure|
    joins(:compte)
      .avec_nombre_evaluations_et_derniere_evaluation
      .where("comptes.structure_id" => structure)
      .order("date_derniere_evaluation DESC NULLS LAST")
  }
  scope :avec_nombre_evaluations_et_derniere_evaluation, lambda {
    left_outer_joins(:evaluations)
      .group(:id)
      .select('campagnes.*,
              COUNT(evaluations.id) AS nombre_evaluations,
              MAX(evaluations.created_at) AS date_derniere_evaluation')
  }
  scope :par_code, ->(code) { where code: code.upcase }
  scope :active, -> { where(active: true) }
  scope :privee, -> { where(privee: true) }
  scope :avec_situation, lambda { |situation|
    joins(:situations_configurations).where(situations_configurations: {
                                              situation_id: situation&.id
                                            })
  }

  scope :libelle_ou_code_contient, lambda { |terme|
    motif = "%#{sanitize_sql_like(terme.to_s)}%"
    where("unaccent(campagnes.libelle) ILIKE unaccent(:motif) OR campagnes.code ILIKE :motif",
          motif: motif)
  }

  scope :situation_id_in, lambda { |*ids|
    where(id: SituationConfiguration.where(situation_id: ids.flatten).select(:campagne_id))
  }

  def self.ransackable_scopes(_auth_object = nil)
    %i[libelle_ou_code_contient situation_id_in]
  end

  def self.ransackable_scopes_skip_sanitize_args
    %i[libelle_ou_code_contient]
  end

  def display_name
    libelle
  end

  def evapro?
    parcours_type&.diagnostic_entreprise?
  end

  def questionnaire_pour(situation)
    sc = situations_configurations.find_by(situation: situation)
    sc.present? ? sc.questionnaire_utile : situation.questionnaire
  end

  def avec_competences_transversales?
    configuration_inclus?(&:competences_transversales?)
  end

  def avec_diagnostic?
    configuration_inclus?(&:diagnostic?)
  end

  def avec_positionnement?(competence)
    configuration_inclus?(&:"#{competence}?")
  end

  def genere_code_unique
    return if self[:code].present?
    return if compte.blank?

    self[:code] = GenerateurCode.new(Campagne, :code).genere(code_postal_structure)
  end

  private

  def code_postal_structure
    structure_code_postal.to_s.gsub(/[^0-9]/, "").presence
  end

  def configuration_inclus?
    situations_configurations.any? do |configuration|
      yield(configuration.situation)
    end
  end

  def initialise_situations
    return if situations_configurations.any?

    initialise_situations_optionnelles
    # rubocop:disable Rails/FindEach
    parcours_type.situations_configurations
                 .includes(situation: :questionnaire)
                 .each do |situation_configuration|
      # rubocop:enable Rails/FindEach
      construit_situation_configuration(situation_configuration)
    end
  end

  def initialise_situations_optionnelles
    return if options_personnalisation.blank?
    return unless options_personnalisation.include? Situation::PLAN_DE_LA_VILLE

    situation = Situation.find_by nom_technique: Situation::PLAN_DE_LA_VILLE

    situations_configurations.build situation_id: situation.id
  end

  def construit_situation_configuration(situation_configuration)
    situations_configurations.build situation_id: situation_configuration.situation_id,
                                    questionnaire_id: questionnaire_id(situation_configuration)
  end

  def questionnaire_id(situation_configuration)
    if situation_configuration.livraison_sans_redaction? && option_incluse?("redaction")
      Questionnaire.find_by(nom_technique: Questionnaire::LIVRAISON_AVEC_REDACTION).id
    elsif situation_configuration.bienvenue?
      questionnaire_id_pour_bienvenue
    else
      situation_configuration.questionnaire_id
    end
  end

  def questionnaire_id_pour_bienvenue
    if option_incluse?("autopositionnement") && option_incluse?("questionnaire_sante")
      Questionnaire.find_by(nom_technique: Questionnaire::SOCIODEMOGRAPHIQUE_AUTOPOSITIONNEMENT_SANTE).id
    elsif option_incluse?("autopositionnement")
      Questionnaire.find_by(nom_technique: Questionnaire::SOCIODEMOGRAPHIQUE_AUTOPOSITIONNEMENT).id
    elsif option_incluse?("questionnaire_sante")
      Questionnaire.find_by(nom_technique: Questionnaire::SOCIODEMOGRAPHIQUE_SANTE).id
    end
  end

  def option_incluse?(option)
    options_personnalisation.present? && options_personnalisation.include?(option)
  end

  def libelle_unique_pour_structure
    return if compte&.structure.blank?
    return unless campagne_existe_dans_structure?

    errors.add(:libelle, I18n.t("activerecord.errors.models.campagne.attributes.libelle.unique"))
  end

  def campagne_existe_dans_structure?
    Campagne.joins(:compte)
            .where.not(id: id)
            .where("LOWER(campagnes.libelle) = ?", libelle&.strip&.downcase)
            .where(comptes: { structure_id: compte.structure_id })
            .exists?
  end
end

class ParcoursType < ApplicationRecord
  self.implicit_order_column = "created_at"
  TYPES_DE_PROGRAMME = %i[diagnostic positionnement diagnostic_entreprise].freeze

  validates :libelle, :duree_moyenne, presence: true
  validates :nom_technique, presence: true, uniqueness: true

  has_many :situations_configurations, lambda {
                                         order(position: :asc)
                                       }, dependent: :destroy
  has_many :opco_parcours_types, dependent: :destroy
  accepts_nested_attributes_for :situations_configurations, allow_destroy: true

  enum :type_de_programme, TYPES_DE_PROGRAMME.zip(TYPES_DE_PROGRAMME.map(&:to_s)).to_h

  acts_as_paranoid

  scope :libelle_nom_technique_ou_description_contient, lambda { |terme|
    where("unaccent(parcours_type.libelle) ILIKE unaccent(:motif) " \
          "OR unaccent(parcours_type.nom_technique) ILIKE unaccent(:motif) " \
          "OR unaccent(parcours_type.description) ILIKE unaccent(:motif)",
          motif: "%#{sanitize_sql_like(terme.to_s)}%")
  }

  def self.ransackable_scopes(_auth_object = nil)
    %i[libelle_nom_technique_ou_description_contient]
  end

  def self.ransackable_scopes_skip_sanitize_args
    %i[libelle_nom_technique_ou_description_contient]
  end

  def self.types_programmes_eva
    %i[diagnostic positionnement]
  end

  def diagnostic_entreprise?
    type_de_programme.to_sym == :diagnostic_entreprise
  end

  def display_name
    libelle
  end

  def option_redaction?
    situations_configurations.map(&:nom_technique).include?("livraison")
  end

  NOM_TECHNIQUE_GENERIQUE = "eva-entreprise"
  def evapro_generique?
    nom_technique == NOM_TECHNIQUE_GENERIQUE
  end

  def evapro_opco?
    nom_technique.start_with?("eva-entreprise-")
  end

  def self.find_evapro_generique!
    find_by!(nom_technique: NOM_TECHNIQUE_GENERIQUE)
  end
end

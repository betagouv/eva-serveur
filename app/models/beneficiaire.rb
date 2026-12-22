class Beneficiaire < ApplicationRecord
  NOM_ANONYME = "Bénéficiaire anonyme".freeze

  include RechercheSansAccent

  belongs_to :compte, optional: true
  has_many :evaluations, dependent: :destroy
  validates :nom, presence: true
  validates :code_beneficiaire, presence: true, format: { with: /\A[A-Z0-9]+\z/ },
            uniqueness: { case_sensitive: false, conditions: -> { with_deleted } }

  before_validation :genere_code_beneficiaire_unique

  acts_as_paranoid

  scope :par_date_creation_asc, -> { order(created_at: :asc) }
  scope :sauf_pour, ->(id) { where.not(id: id) }
  scope :statut_suivi_in, lambda { |*statuts|
    Beneficiaires::StatutSuivi.filtre_par_statuts(all, statuts.flatten)
  }
  scope :en_difficulte, -> { statut_suivi_in(EvaluationsEva::StatutSuivi::STATUTS_FILTRE) }

  scope :nom_contient, lambda { |terme|
    motif = "%#{sanitize_sql_like(terme.to_s)}%"
    where("REPLACE(unaccent(beneficiaires.nom), '-', ' ') " \
          "ILIKE REPLACE(unaccent(:motif), '-', ' ')", motif: motif)
  }

  scope :nom_ou_code_contient, lambda { |terme|
    motif = "%#{sanitize_sql_like(terme.to_s)}%"
    where("REPLACE(unaccent(beneficiaires.nom), '-', ' ') " \
          "ILIKE REPLACE(unaccent(:motif), '-', ' ') " \
          "OR beneficiaires.code_beneficiaire ILIKE :motif", motif: motif)
  }

  def self.ransack_unaccent_attributes
    %w[nom]
  end

  def self.ransackable_scopes(_auth_object = nil)
    %i[statut_suivi_in nom_ou_code_contient]
  end

  def self.ransackable_scopes_skip_sanitize_args
    %i[nom_ou_code_contient]
  end

  def anonyme?
    anonymise_le.present?
  end

  def display_name
    "#{nom} - #{code_beneficiaire}"
  end

  def genere_code_beneficiaire_unique
    return if self[:code_beneficiaire].present?

    self[:code_beneficiaire] = GenerateurCode.new(Beneficiaire, :code_beneficiaire).genere
  end
end

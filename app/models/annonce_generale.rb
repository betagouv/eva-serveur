class AnnonceGenerale < ApplicationRecord
  validates :texte, presence: true

  scope :texte_contient, lambda { |terme|
    where("unaccent(annonce_generales.texte) ILIKE unaccent(:motif)",
          motif: "%#{sanitize_sql_like(terme.to_s)}%")
  }

  def self.ransackable_scopes(_auth_object = nil)
    %i[texte_contient]
  end

  def self.ransackable_scopes_skip_sanitize_args
    %i[texte_contient]
  end

  def display_name
    "Annonce"
  end
end

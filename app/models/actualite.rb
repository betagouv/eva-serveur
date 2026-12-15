class Actualite < ApplicationRecord
  has_one_attached :illustration
  enum :categorie, { blog: 0, assistance: 1, evolution: 2 }

  validates :titre, :contenu, :categorie, presence: true
  validates :titre, length: { maximum: 100 }

  scope :titre_ou_contenu_contient, lambda { |terme|
    where("unaccent(actualites.titre) ILIKE unaccent(:motif) " \
          "OR unaccent(actualites.contenu) ILIKE unaccent(:motif)",
          motif: "%#{sanitize_sql_like(terme.to_s)}%")
  }

  def self.ransackable_scopes(_auth_object = nil)
    %i[titre_ou_contenu_contient]
  end

  def self.ransackable_scopes_skip_sanitize_args
    %i[titre_ou_contenu_contient]
  end

  def self.tableau_de_bord(ability)
    accessible_by(ability)
      .order(created_at: :desc)
      .includes(illustration_attachment: :blob)
  end

  def display_name
    titre
  end

  def recentes_sauf_moi(nombre)
    Actualite.order(created_at: :desc).where.not(id: id).first(nombre)
  end
end

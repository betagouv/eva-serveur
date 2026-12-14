class SourceAide < ApplicationRecord
  enum :categorie, { prise_en_main: 0, animer_restituer: 1, presenter_eva: 2 }
  enum :type_document, { video: 0, pdf: 1, repertoire: 2, web_doc: 3 }

  validates :titre, :description, :url, :categorie, :type_document, presence: true

  scope :titre_ou_description_contient, lambda { |terme|
    motif = "%#{sanitize_sql_like(terme.to_s)}%"
    where("unaccent(source_aides.titre) ILIKE unaccent(:motif) " \
          "OR unaccent(source_aides.description) ILIKE unaccent(:motif)", motif: motif)
  }

  def self.ransackable_scopes(_auth_object = nil)
    %i[titre_ou_description_contient]
  end

  def self.ransackable_scopes_skip_sanitize_args
    %i[titre_ou_description_contient]
  end

  def display_name
    titre
  end

  def domaine
    URI.parse(url).host || url
  rescue URI::InvalidURIError
    url
  end

  def self.sources_par_categorie
    order(:categorie).each_with_object({}) do |source, result|
      result[source.categorie] ||= []
      result[source.categorie] << source
    end
  end
end

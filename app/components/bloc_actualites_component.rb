class BlocActualitesComponent < ViewComponent::Base
  NOMBRE_ACTUALITES = 4
  CLASSES_CARTE_A_LA_UNE = [ "fr-card--horizontal", "bloc-actualites__une" ].freeze

  def initialize(actualites:)
    @actualites = actualites.first(NOMBRE_ACTUALITES)
  end

  def render?
    @actualites.any?
  end

  def actualite_a_la_une
    @actualites.first
  end

  def actualites_suivantes
    @actualites.drop(1)
  end

  def carte(actualite, taille:, classes: [])
    CardComponent.new(
      titre: actualite.titre,
      url: helpers.admin_actualite_path(actualite),
      image_url: (helpers.cdn_for(actualite.illustration) if actualite.illustration.attached?),
      image_alt: "",
      size: taille,
      classes: classes,
      badges: [ {
        contenu: I18n.t(actualite.categorie, scope: "activerecord.attributes.actualite.categories"),
        class_couleur: helpers.classe_badge_categorie_actualite(actualite.categorie)
      } ],
      detail_start: I18n.l(actualite.created_at, format: :sans_heure)
    )
  end
end

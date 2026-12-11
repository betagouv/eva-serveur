class FiltresListeComponent < ViewComponent::Base
  renders_many :filtres, ->(filtre) { filtre }
  renders_many :filtres_rapides, ->(filtre) { filtre }

  def initialize(id:, url:, recherche: nil, q: {}, parametres: {}, filtres_actifs: [])
    @id = id
    @url = url
    @recherche = recherche
    @q = (q || {}).to_h.with_indifferent_access
    @parametres = parametres.compact_blank
    @filtres_actifs = filtres_actifs
  end

  def with_filtre_recherche(**options)
    with_filtre(FiltresListe::FiltreRechercheComponent.new(q: @q, **options))
  end

  def with_filtre_cases(**options)
    with_filtre(FiltresListe::FiltreCasesComponent.new(q: @q, **options))
  end

  def with_filtre_periode(**options)
    with_filtre(FiltresListe::FiltrePeriodeComponent.new(q: @q, **options))
  end

  def with_filtre_rapide(**options)
    filtre_rapide = FiltresListe::FiltreRapideComponent.new(formulaire: id_formulaire, **options)
    with_filtres_rapide(filtre_rapide)
  end

  def id_formulaire
    "#{@id}-formulaire"
  end

  def barre_recherche
    BarreRechercheComponent.new(champ: "q[#{@recherche[:champ]}]",
                                valeur: @q[@recherche[:champ]],
                                libelle: @recherche[:libelle],
                                libelle_bouton: @recherche[:libelle_bouton])
  end

  def lien_liste(parametres)
    [ @url, parametres.compact_blank.to_query.presence ].compact.join("?")
  end
end

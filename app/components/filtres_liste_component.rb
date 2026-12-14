class FiltresListeComponent < ViewComponent::Base
  renders_many :filtres, ->(filtre) { filtre }
  renders_many :filtres_rapides, ->(filtre) { filtre }

  def initialize(id:, url:, parametres_conserves:, parametres_soumis:, recherche: nil, q: {},
                 filtres_actifs: [])
    @id = id
    @url = url
    @recherche = recherche
    @q = (q.respond_to?(:to_unsafe_h) ? q.to_unsafe_h : (q || {}).to_h).with_indifferent_access
    @parametres_conserves = parametres_conserves.to_h.with_indifferent_access.compact_blank
    @parametres_soumis = parametres_soumis.compact_blank
    @filtres_actifs = filtres_actifs
  end

  def with_filtre_recherche(**options)
    with_filtre(FiltresListe::FiltreRechercheComponent.new(q: @q, **options))
  end

  def with_filtre_cases_a_cocher(champ:, **options)
    with_filtre(FiltresListe::FiltreChoixComponent.new(type: :case_a_cocher, nom: "q[#{champ}][]",
                                                       choisies: @q[champ], **options))
  end

  def with_filtre_periode(**options)
    with_filtre(FiltresListe::FiltrePeriodeComponent.new(q: @q, **options))
  end

  def with_filtre_boutons_radio(choisie:, **options)
    with_filtre(FiltresListe::FiltreChoixComponent.new(type: :bouton_radio, choisies: choisie,
                                                       **options))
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

  def parametres_reinitialises
    @parametres_conserves.except(*@filtres_actifs.flat_map(&:parametres_retires))
  end

  def lien_liste(parametres)
    [ @url, parametres.compact_blank.to_query.presence ].compact.join("?")
  end
end

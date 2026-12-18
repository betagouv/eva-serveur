module QuestionsGlisserDeposer
  class FiltresActifs
    CHAMP_RECHERCHE = "libelle_or_nom_technique_cont".freeze

    def initialize(q)
      @filtres_actifs = FiltresListe::FiltresActifs.new(
        q, cles_tags: "admin.questions_glisser_deposer.filtres.tags",
           definitions: [ { type: :recherche, cle: CHAMP_RECHERCHE, tag: :recherche } ]
      )
    end

    delegate :filtres, to: :@filtres_actifs
  end
end

module SourceAides
  class FiltresActifs
    def initialize(q)
      @filtres_actifs = FiltresListe::FiltresActifs.new(
        q, cles_tags: "admin.source_aides.filtres.tags",
           definitions: [
             { type: :recherche, cle: "titre_ou_description_contient", tag: :recherche },
             { type: :liste, cle: "categorie_in", tag: :categorie,
               traduction: "activerecord.attributes.source_aide.categories" }
           ]
      )
    end

    delegate :filtres, to: :@filtres_actifs
  end
end

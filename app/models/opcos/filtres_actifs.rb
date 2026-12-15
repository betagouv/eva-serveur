module Opcos
  class FiltresActifs
    def initialize(q)
      @filtres_actifs = FiltresListe::FiltresActifs.new(
        q, cles_tags: "admin.opcos.filtres.tags",
           definitions: [
             { type: :recherche, cle: "nom_contient", tag: :recherche },
             { type: :liste, cle: "financeur_in", tag: :financeur,
               traduction: "admin.opcos.filtres.financeurs" }
           ]
      )
    end

    delegate :filtres, to: :@filtres_actifs
  end
end

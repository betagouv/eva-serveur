module Situations
  class FiltresActifs
    def initialize(q)
      @filtres_actifs = FiltresListe::FiltresActifs.new(
        q, cles_tags: "admin.situations.filtres.tags",
           definitions: [
             { type: :recherche, cle: "libelle_nom_technique_ou_description_contient",
               tag: :recherche }
           ]
      )
    end

    delegate :filtres, to: :@filtres_actifs
  end
end

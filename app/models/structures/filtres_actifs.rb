module Structures
  class FiltresActifs
    def initialize(q, statistique: nil)
      @filtres_actifs = FiltresListe::FiltresActifs.new(
        q, cles_tags: "admin.structures.filtres.tags",
           statistique: statistique,
           traduction_statistiques: "admin.structures.filtres.statistiques",
           definitions: [
             { type: :recherche, cle: "nom_contains_unaccent", tag: :recherche },
             { type: :liste, cle: "type_structure_eq", tag: :type_structure,
               traduction: "activerecord.attributes.structure.type_structure" },
             { type: :liste, cle: "usage_in", tag: :usage,
               traduction: "activerecord.attributes.structure.usage" },
             { type: :liste, cle: "region_in", tag: :region },
             { type: :date, cle: "created_at_gteq", tag: :depuis },
             { type: :date, cle: "created_at_lteq", tag: :avant }
           ]
      )
    end

    delegate :filtres, to: :@filtres_actifs
  end
end

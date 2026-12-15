module ParcoursTypes
  class FiltresActifs
    def initialize(q)
      @filtres_actifs = FiltresListe::FiltresActifs.new(
        q, cles_tags: "admin.parcours_type.filtres.tags",
           definitions: [
             { type: :recherche, cle: "libelle_nom_technique_ou_description_contient",
               tag: :recherche },
             { type: :liste, cle: "type_de_programme_in", tag: :type_de_programme,
               traduction: "activerecord.attributes.parcours_type.types_de_programme" },
             { type: :date, cle: "created_at_gteq", tag: :depuis },
             { type: :date, cle: "created_at_lteq", tag: :avant }
           ]
      )
    end

    delegate :filtres, to: :@filtres_actifs
  end
end

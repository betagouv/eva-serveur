module Campagnes
  class FiltresActifs
    def initialize(q, comptes:, structures:, situations: Situation.all)
      @filtres_actifs = FiltresListe::FiltresActifs.new(
        q, cles_tags: "admin.campagnes.filtres.tags",
           definitions: [
             { type: :recherche, cle: "libelle_ou_code_contient", tag: :recherche },
             { type: :relation, cle: "compte_structure_id_eq", tag: :structure,
               relation: structures, attribut: :nom },
             { type: :relation, cle: "compte_id_eq", tag: :compte, relation: comptes,
               attribut: :display_name },
             { type: :liste, cle: "situation_id_in", tag: :situation, relation: situations,
               attribut: :libelle },
             { type: :date, cle: "created_at_gteq", tag: :depuis },
             { type: :date, cle: "created_at_lteq", tag: :avant }
           ]
      )
    end

    delegate :filtres, to: :@filtres_actifs
  end
end

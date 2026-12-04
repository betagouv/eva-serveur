module Beneficiaires
  class FiltresActifs
    def initialize(q, campagnes:, structures:)
      @filtres_actifs = FiltresListe::FiltresActifs.new(
        q, cles_tags: "admin.beneficiaires.filtres.tags",
           definitions: [
             { type: :recherche, cle: "nom_ou_code_contient", tag: :recherche },
             { type: :relation, cle: "evaluations_campagne_compte_structure_id_eq",
               tag: :structure, relation: structures, attribut: :nom },
             { type: :relation, cle: "evaluations_campagne_id_eq", tag: :campagne,
               relation: campagnes, attribut: :libelle },
             { type: :liste, cle: "statut_suivi_in", tag: :suivi, traduction: "statut_suivi" },
             { type: :date, cle: "created_at_gteq", tag: :depuis },
             { type: :date, cle: "created_at_lteq", tag: :avant }
           ]
      )
    end

    delegate :filtres, to: :@filtres_actifs
  end
end

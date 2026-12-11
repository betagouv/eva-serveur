module EvaluationsEva
  class FiltresActifs
    CLES_FILTRES_PAR_ID = { structures: "campagne_compte_structure_id_eq",
                            campagnes: "campagne_id_eq",
                            responsables: "responsable_suivi_id_eq" }.freeze

    def initialize(q, campagnes:, structures:, responsables:)
      @filtres_actifs = FiltresListe::FiltresActifs.new(
        q, cles_tags: "admin.evaluations_eva.filtres.tags",
           definitions: [
             { type: :recherche, cle: "beneficiaire_nom_ou_code_contient", tag: :recherche },
             { type: :relation, cle: "campagne_compte_structure_id_eq", tag: :structure,
               relation: structures, attribut: :nom },
             { type: :relation, cle: "campagne_id_eq", tag: :campagne,
               relation: campagnes, attribut: :libelle },
             { type: :date, cle: "debutee_le_gteq", tag: :depuis },
             { type: :date, cle: "debutee_le_lteq", tag: :avant },
             { type: :relation, cle: "responsable_suivi_id_eq", tag: :responsable,
               relation: responsables, attribut: :display_name },
             { type: :liste, cle: "statut_suivi_in", tag: :suivi, traduction: "statut_suivi" }
           ]
      )
    end

    delegate :filtres, to: :@filtres_actifs
  end
end

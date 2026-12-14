module Comptes
  class FiltresActifs
    def initialize(q, structures:, statistique: nil)
      @filtres_actifs = FiltresListe::FiltresActifs.new(
        q, cles_tags: "admin.comptes.filtres.tags",
           statistique: statistique,
           traduction_statistiques: "admin.comptes.filtres.statistiques",
           definitions: [
             { type: :recherche, cle: "nom_prenom_ou_email_contient", tag: :recherche },
             { type: :liste, cle: "statut_validation_in", tag: :acces,
               traduction: "activerecord.attributes.compte.statuts_validation" },
             { type: :relation, cle: "structure_id_eq", tag: :structure,
               relation: structures, attribut: :nom },
             { type: :liste, cle: "role_in", tag: :role,
               traduction: "activerecord.attributes.compte.roles" },
             { type: :date, cle: "created_at_gteq", tag: :depuis },
             { type: :date, cle: "created_at_lteq", tag: :avant },
             { type: :liste, cle: "structure_type_structure_eq", tag: :type_structure,
               traduction: "activerecord.attributes.structure.type_structure" },
             { type: :liste, cle: "structure_region_in", tag: :region }
           ]
      )
    end

    delegate :filtres, to: :@filtres_actifs
  end
end

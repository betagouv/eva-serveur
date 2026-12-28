module Beneficiaires
  class StatutSuivi
    STATUT_SANS_SUIVI = "non_concerne".freeze

    def self.par_beneficiaire(ids)
      Beneficiaire.where(id: ids).pluck(:id, sql_statut_suivi).to_h
    end

    # Le statut de suivi de la dernière évaluation suivie du bénéficiaire
    def self.sql_statut_suivi
      derniere_evaluation_suivie = EvaluationEva
        .where("evaluations.beneficiaire_id = beneficiaires.id")
        .suivies
        .order(debutee_le: :desc)
        .limit(1)
        .select(EvaluationsEva::StatutSuivi.sql_statut_suivi)

      Arel.sql("COALESCE((#{derniere_evaluation_suivie.to_sql}), '#{STATUT_SANS_SUIVI}')")
    end

    def self.filtre_par_statuts(relation, statuts)
      relation.where("#{sql_statut_suivi} IN (?)",
                     statuts & EvaluationsEva::StatutSuivi::STATUTS_FILTRE)
    end

    def self.en_difficulte(relation)
      relation.where("#{sql_statut_suivi} <> '#{STATUT_SANS_SUIVI}'")
    end

    def self.en_difficulte?(statut)
      statut.present? && statut != STATUT_SANS_SUIVI
    end

    def self.sql_ordre_de_tri
      EvaluationsEva::StatutSuivi.sql_ordre_de_tri_pour(sql_statut_suivi)
    end
  end
end

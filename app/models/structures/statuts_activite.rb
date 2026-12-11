module Structures
  # Mêmes résultats que les scopes de Structure du même nom, mais le nombre et la date
  # des évaluations de chaque structure ne sont calculés qu'une fois pour tous les statuts.
  class StatutsActivite
    STATUTS_SELON_EVALUATIONS = %i[non_activees actives inactives abandonnistes].freeze
    STATUTS = [ :sans_campagne, :pas_vraiment_utilisatrices, *STATUTS_SELON_EVALUATIONS ].freeze

    def initialize
      @ids = {}
    end

    def ids(statut)
      @ids[statut] ||= if STATUTS_SELON_EVALUATIONS.include?(statut)
                         ids_selon_evaluations(statut)
      else
                         Structure.public_send(statut).ids
      end
    end

    private

    def ids_selon_evaluations(statut)
      il_y_a_deux_mois = 2.months.ago
      il_y_a_six_mois = 6.months.ago
      activite.filter_map do |id, nombre, derniere|
        id if correspond?(statut, nombre, derniere, il_y_a_deux_mois, il_y_a_six_mois)
      end
    end

    def correspond?(statut, nombre, derniere, il_y_a_deux_mois, il_y_a_six_mois)
      case statut
      when :non_activees then nombre.between?(1, 3)
      when :actives then nombre > 3 && derniere > il_y_a_deux_mois
      when :inactives then nombre > 3 && derniere.between?(il_y_a_six_mois, il_y_a_deux_mois)
      when :abandonnistes then nombre > 3 && derniere < il_y_a_six_mois
      end
    end

    def activite
      @activite ||= Structure.joins_evaluations_et_groupe
                             .pluck(Arel.sql("structures.id"),
                                    Arel.sql("COUNT(evaluations.id)"),
                                    Arel.sql("MAX(evaluations.created_at)"))
    end
  end
end

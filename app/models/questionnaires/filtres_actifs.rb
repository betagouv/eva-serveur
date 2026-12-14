module Questionnaires
  class FiltresActifs
    def initialize(q, questions:)
      @filtres_actifs = FiltresListe::FiltresActifs.new(
        q, cles_tags: "admin.questionnaires.filtres.tags",
           definitions: [
             { type: :recherche, cle: "libelle_contains_unaccent", tag: :recherche },
             { type: :relation, cle: "questions_id_eq", tag: :question,
               relation: questions, attribut: :display_name }
           ]
      )
    end

    delegate :filtres, to: :@filtres_actifs
  end
end

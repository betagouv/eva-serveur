module Admin
  module SituationsHelper
    def lien_questionnaire_ou_non_applicable(questionnaire)
      return t("admin.situations.tableau.non_applicable") if questionnaire.blank?

      link_to questionnaire.libelle, admin_questionnaire_path(questionnaire)
    end
  end
end

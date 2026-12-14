require "rails_helper"

describe Admin::SituationsHelper, type: :helper do
  describe "#lien_questionnaire_ou_non_applicable" do
    context "quand la situation a un questionnaire" do
      let(:questionnaire) { create :questionnaire, libelle: "Questionnaire tri" }

      it "affiche un lien vers le questionnaire" do
        expect(Capybara.string(helper.lien_questionnaire_ou_non_applicable(questionnaire)))
          .to have_link("Questionnaire tri", href: admin_questionnaire_path(questionnaire))
      end
    end

    context "quand la situation n'a pas de questionnaire" do
      it "affiche N/A" do
        expect(helper.lien_questionnaire_ou_non_applicable(nil))
          .to eq I18n.t("admin.situations.tableau.non_applicable")
      end
    end
  end
end

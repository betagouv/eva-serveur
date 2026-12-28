require "rails_helper"

describe "Admin - Bénéficiaires", type: :request do
  describe "formulaire de sélection" do
    let!(:compte_admin) { create :compte_admin }
    let(:campagne) { create :campagne, compte: compte_admin }
    let!(:premier) { create(:evaluation, :eva, campagne: campagne).beneficiaire }
    let!(:second) { create(:evaluation, :eva, campagne: campagne).beneficiaire }

    around do |exemple|
      Bullet.enable = false
      ActionController::Base.allow_forgery_protection = true
      exemple.run
    ensure
      ActionController::Base.allow_forgery_protection = false
      Bullet.enable = true
    end

    before { sign_in compte_admin }

    context "quand le tableau est affiché sans rechargement de la page (recherche, onglet)" do
      it "garde un jeton accepté par la fusion, qui envoie ce formulaire à une autre adresse" do
        get admin_beneficiaires_path
        jeton = Nokogiri::HTML(response.body)
                        .at_css("#beneficiaires-selection input[name=authenticity_token]")["value"]

        post fusionner_admin_beneficiaires_path,
             params: { authenticity_token: jeton, beneficiaire_ids: [ premier.id, second.id ] }

        expect(response).to have_http_status(:found)
      end
    end
  end
end

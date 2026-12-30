require "rails_helper"

describe "Admin - Bénéficiaires", type: :request do
  describe "Détail d'un bénéficiaire" do
    let!(:compte_admin) { create :compte_admin }
    let(:campagne) { create :campagne, compte: compte_admin }
    let(:beneficiaire) { create(:evaluation, :eva, campagne: campagne, **attributs).beneficiaire }
    let(:attributs) { {} }
    let(:titre) { Nokogiri::HTML(response.body).at_css("#page_title") }

    around do |exemple|
      Bullet.enable = false
      exemple.run
    ensure
      Bullet.enable = true
    end

    before do
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with("DATE_STATUT_SUIVI").and_return("2020-01-01")
      sign_in compte_admin
      get admin_beneficiaire_path(beneficiaire)
    end

    context "quand le bénéficiaire a un badge de suivi" do
      let(:attributs) do
        { synthese_competences_de_base: :illettrisme_potentiel, completude: "complete" }
      end

      it "garde le titre et affiche la pastille d'alerte à sa droite" do
        expect(titre.text.squish).to include(beneficiaire.display_name)
        expect(titre.at_css(".ellipse--alerte")).not_to be_nil
        expect(titre.name).to eq("h1")
      end
    end

    context "quand le bénéficiaire n'a pas de badge de suivi" do
      it "affiche le titre sans pastille" do
        expect(titre.text.squish).to include(beneficiaire.display_name)
        expect(titre.at_css(".ellipse--alerte")).to be_nil
      end
    end
  end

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

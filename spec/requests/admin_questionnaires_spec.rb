require "rails_helper"

describe "Admin Questionnaires", type: :request do
  let(:compte) { create :compte_superadmin }

  before { sign_in compte }

  describe "GET index" do
    it "affiche le tableau DSFR avec la barre de filtres au-dessus, sans barre latérale" do
      get admin_questionnaires_path

      expect(response.body).to include('id="questionnaires-filtres"')
      expect(response.body).to include("data-filtres-liste-conteneur")
      expect(response.body).to include('data-filtres-liste-zone="resultats"')
      expect(response.body).to include('id="filtre-question"')
      expect(response.body).not_to include('id="filters_sidebar_section"')
      expect(response.body).not_to include('id="action_items_sidebar_section"')
    end

    it "regroupe l'import et l'ajout dans la rangée d'actions du titre" do
      get admin_questionnaires_path

      boutons = Capybara.string(response.body).all("#titlebar_right .titlebar-actions > a")
      expect(boutons.map { it.text.strip })
        .to eq [ I18n.t("admin.questionnaires.titre.importer"),
                 I18n.t("admin.questionnaires.titre.nouveau") ]
    end

    context "avec un compte en lecture seule" do
      let(:compte) { create :compte_conseiller, structure: create(:structure_locale, :avec_admin) }

      it "ne propose pas d'ajouter un questionnaire" do
        get admin_questionnaires_path

        expect(response).to have_http_status(:ok)
        expect(response.body).not_to include(I18n.t("admin.questionnaires.titre.nouveau"))
      end
    end
  end

  describe "GET questions en JSON, pour le filtre Question" do
    it "renvoie le libellé affiché des questions trouvées" do
      question = create :question_saisie, libelle: "Ma question"

      get admin_questions_path(format: :json, q: { libelle_or_nom_technique_i_cont: "ma quest" })

      attendu = a_hash_including("id" => question.id, "display_name" => question.display_name)
      expect(response.parsed_body).to include(attendu)
    end
  end
end

require 'rails_helper'

describe 'Admin - Questionnaire', type: :feature do
  before { se_connecter_comme_superadmin }

  describe 'index' do
    let!(:questionnaire) { create :questionnaire, libelle: 'Numératie et Litératie' }

    before { visit admin_questionnaires_path }

    it { expect(page).to have_content 'Numératie et Litératie' }

    it "propose l'ajout et l'import d'un questionnaire à côté du titre" do
      within("#title_bar") do
        chemin_import = admin_import_xls_path(model: "questionnaire",
                                              redirect_to: admin_questionnaires_path)
        expect(page).to have_link I18n.t("admin.questionnaires.titre.importer"), href: chemin_import
        click_link I18n.t("admin.questionnaires.titre.nouveau")
      end

      expect(page).to have_current_path(new_admin_questionnaire_path)
    end

    it "affiche le nombre de questionnaires sous le tableau" do
      create :questionnaire, libelle: "Autre"
      visit admin_questionnaires_path

      nombre = I18n.t("admin.questionnaires.tableau.nombre_questionnaires", count: 2)
      expect(page).to have_content nombre
    end

    it "recherche dans le libellé, sans tenir compte des accents" do
      create :questionnaire, libelle: "Sécurité"
      visit admin_questionnaires_path

      fill_in I18n.t("admin.questionnaires.filtres.rechercher"), with: "litera"
      click_button I18n.t("admin.questionnaires.filtres.lancer_recherche")

      within("#referentiel-component") do
        expect(page).to have_content "Numératie et Litératie"
        expect(page).not_to have_content "Sécurité"
      end
      tag = I18n.t("admin.questionnaires.filtres.tags.recherche", valeur: "litera")
      expect(page).to have_link tag
    end

    it "rappelle la saisie quand la recherche ne trouve aucun questionnaire" do
      visit admin_questionnaires_path
      fill_in I18n.t("admin.questionnaires.filtres.rechercher"), with: "introuvable"
      click_button I18n.t("admin.questionnaires.filtres.lancer_recherche")

      expect(page).to have_content I18n.t("admin.filtres_liste.aucun_resultat.recherche",
                                          recherche: "introuvable")
    end

    context "avec filtre par question" do
      let(:question_associee) { create(:question_saisie, libelle: "Question filtre") }
      let!(:questionnaire_filtre) do
        create(:questionnaire, libelle: "Questionnaire filtré", questions: [ question_associee ])
      end
      let!(:questionnaire_hors_filtre) do
        create(:questionnaire, libelle: "Questionnaire non filtré")
      end

      it "n'affiche que les questionnaires contenant la question, avec un tag pour le retirer" do
        visit admin_questionnaires_path(q: { questions_id_eq: question_associee.id })

        expect(page).to have_content("Questionnaire filtré")
        expect(page).not_to have_content("Questionnaire non filtré")

        click_link I18n.t("admin.questionnaires.filtres.tags.question",
                          valeur: question_associee.display_name)
        expect(page).to have_content("Questionnaire non filtré")
      end
    end
  end

  describe 'show' do
    let!(:questionnaire) { create :questionnaire }

    before { visit admin_questionnaire_path(questionnaire) }

    it "propose les exports sous forme de boutons de téléchargement" do
      within("#action_items_sidebar_section") do
        {
          "exporter_questionnaire" => export_admin_questionnaire_path(questionnaire),
          "exporter_questions" => export_questions_admin_questionnaire_path(questionnaire)
        }.each do |cle, chemin|
          lien = find_link(I18n.t("admin.questionnaires.action_items.#{cle}"))
          expect(lien[:href]).to eq chemin
          expect(lien[:class]).to include("fr-btn", "fr-icon-download-line")
          expect(lien[:download]).not_to be_nil
        end
      end
    end
  end

  describe 'création' do
    before do
      visit new_admin_questionnaire_path
      fill_in :questionnaire_libelle, with: 'Evaluation Formation'
      fill_in :questionnaire_nom_technique, with: 'evaluation_formation'
    end

    it do
      expect { click_on 'Créer' }.to(change(Questionnaire, :count))
      expect(page).to have_content 'Evaluation Formation'
    end
  end
end

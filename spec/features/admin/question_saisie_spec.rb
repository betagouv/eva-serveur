require 'rails_helper'

describe 'Admin - Question Saisie', type: :feature do
  before { se_connecter_comme_superadmin }

  describe 'index' do
    let!(:question) do
      create :question_saisie
    end

    before { visit admin_questions_saisies_path }

    it "affiche N/A dans les cellules vides" do
      create(:question_saisie, libelle: "Sans intitulé", nom_technique: "sans_intitule",
categorie: nil)
        .transcriptions.destroy_all
      visit admin_questions_saisies_path
      within("tr", text: "Sans intitulé") do
        expect(page).to have_content(I18n.t("admin.questions.colonnes.non_applicable"), count: 2)
      end
    end

    it "affiche dans la barre basse le compteur et l'export xls" do
      expect(page).to have_content(
        I18n.t("admin.questions_saisies.tableau.nombre_questions", count: 1)
      )
      expect(page).to have_link I18n.t("active_admin.action_items.telechargement_xls.libelle")
    end

    describe "recherche" do
      before do
        create :question_saisie, libelle: "Surface de la place", nom_technique: "surface"
        create :question_saisie, libelle: "Autre", nom_technique: "saisie_parasols"
        visit admin_questions_saisies_path
      end

      it "recherche dans le libellé ou le nom technique et affiche la recherche en tag" do
        fill_in I18n.t("admin.questions_saisies.filtres.rechercher"), with: "parasol"
        click_button I18n.t("admin.questions_saisies.filtres.lancer_recherche")

        expect(page).to have_content "Autre"
        expect(page).to have_no_content "Surface de la place"
        expect(page).to have_link I18n.t("admin.questions_saisies.filtres.tags.recherche",
                                         valeur: "parasol")

        click_link I18n.t("admin.filtres_liste.reinitialiser")
        expect(page).to have_content "Surface de la place"
      end
    end

    it "affiche le bouton de création à droite du titre" do
      within("#titlebar_right") do
        expect(page).to have_link I18n.t("admin.questions_saisies.titre.nouvelle"),
                                  href: new_admin_question_saisie_path
      end
    end

    it "affiche le bouton d'import à droite du titre" do
      expect(find("#titlebar_right")).to have_link(
        I18n.t("admin.questions_saisies.titre.importer"),
        href: admin_import_xls_path(
          type: QuestionSaisie::QUESTION_TYPE,
          model: 'question',
          redirect_to: admin_questions_saisies_path
        )
      )
    end
  end

  describe 'création' do
    before do
      visit new_admin_question_saisie_path
    end

    context 'quand un type saisie est ajouté' do
      before do
        fill_in :question_saisie_libelle, with: 'Question'
        fill_in :question_saisie_nom_technique, with: 'question'
        select 'Numerique', from: :question_saisie_type_saisie
        click_on 'Créer'
      end

      it do
        expect(Question.first.type_saisie).to eq 'numerique'
      end
    end
  end
end

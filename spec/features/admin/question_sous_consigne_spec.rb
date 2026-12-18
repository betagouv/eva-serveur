require 'rails_helper'

describe 'Admin - Question Sous Consigne', type: :feature do
  before { se_connecter_comme_superadmin }

  describe 'index' do
    let!(:question) do
      create :question_sous_consigne
    end
    let!(:transcription) do
      create :transcription, question_id: question.id, ecrit: 'Intitulé sous consigne'
    end

    before { visit admin_question_sous_consignes_path }

    it do
      expect(page).to have_content 'Intitulé sous consigne'
    end

    it "affiche N/A dans une cellule vide" do
      create :question_sous_consigne, libelle: "Sans intitulé", nom_technique: "sans_intitule"
      visit admin_question_sous_consignes_path
      within("tr", text: "Sans intitulé") do
        expect(page).to have_content I18n.t("admin.questions.colonnes.non_applicable")
      end
    end

    it "affiche dans la barre basse le compteur et l'export xls" do
      expect(page).to have_content(
        I18n.t("admin.question_sous_consignes.tableau.nombre_questions", count: 1)
      )
      expect(page).to have_link I18n.t("active_admin.action_items.telechargement_xls.libelle")
    end

    describe "recherche" do
      before do
        create :question_sous_consigne, libelle: "Écouter la consigne",
nom_technique: "consigne_ecoute"
        create :question_sous_consigne, libelle: "Autre", nom_technique: "sous_consigne_feu"
        visit admin_question_sous_consignes_path
      end

      it "recherche dans le libellé ou le nom technique et affiche la recherche en tag" do
        fill_in I18n.t("admin.question_sous_consignes.filtres.rechercher"), with: "feu"
        click_button I18n.t("admin.question_sous_consignes.filtres.lancer_recherche")

        expect(page).to have_content "Autre"
        expect(page).to have_no_content "Écouter la consigne"
        expect(page).to have_link I18n.t("admin.question_sous_consignes.filtres.tags.recherche",
                                         valeur: "feu")

        click_link I18n.t("admin.filtres_liste.reinitialiser")
        expect(page).to have_content "Écouter la consigne"
      end
    end

    it "affiche le bouton de création à droite du titre" do
      within("#titlebar_right") do
        expect(page).to have_link I18n.t("admin.question_sous_consignes.titre.nouvelle"),
                                  href: new_admin_question_sous_consigne_path
      end
    end

    it "affiche le bouton d'import à droite du titre" do
      expect(page).to have_css("#titlebar_right")
      expect(find("#titlebar_right")).to have_link(
        I18n.t("admin.question_sous_consignes.titre.importer"),
        href: admin_import_xls_path(
          type: QuestionSousConsigne::QUESTION_TYPE,
          model: 'question',
          redirect_to: admin_question_sous_consignes_path
        )
      )
    end
  end
end

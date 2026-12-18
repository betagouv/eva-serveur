require 'rails_helper'

describe 'Admin - Question Clic dans Texte', type: :feature do
  before { se_connecter_comme_superadmin }

  describe 'show' do
    let!(:question) do
      create :question_clic_dans_texte, libelle: 'Libellé de la question',
                                        texte_sur_illustration: '## Texte sur l\'illustration'
    end
    let!(:transcription) do
      create :transcription, question_id: question.id, ecrit: 'Comment ça va ?'
    end

    before { visit admin_question_clic_dans_texte_path(question) }

    it 'affiche le libellé de la question et la transcription associée' do
      expect(page).to have_content 'Libellé de la question'
      expect(page).to have_content 'Comment ça va ?'
      expect(page).to have_content 'Texte sur l\'illustration'
      expect(page).to have_css('h2', text: 'Texte sur l\'illustration')
    end
  end

  describe "index" do
    let!(:question) { create :question_clic_dans_texte }
    let!(:transcription) do
      create :transcription, question_id: question.id, ecrit: "Comment ça va ?"
    end

    before { visit admin_questions_clic_dans_texte_path }

    it "affiche l'intitulé de la question" do
      expect(page).to have_content "Comment ça va ?"
    end

    it "affiche N/A dans une cellule vide" do
      create :question_clic_dans_texte, libelle: "Sans intitulé", nom_technique: "sans_intitule"
      visit admin_questions_clic_dans_texte_path
      within("tr", text: "Sans intitulé") do
        expect(page).to have_content I18n.t("admin.questions.colonnes.non_applicable")
      end
    end

    it "affiche dans la barre basse le compteur et l'export xls" do
      expect(page).to have_content(
        I18n.t("admin.questions_clic_dans_texte.tableau.nombre_questions", count: 1)
      )
      expect(page).to have_link I18n.t("active_admin.action_items.telechargement_xls.libelle")
    end

    describe "recherche" do
      before do
        create :question_clic_dans_texte, libelle: "Trouver le mot", nom_technique: "mot"
        create :question_clic_dans_texte, libelle: "Autre", nom_technique: "clic_feu_rouge"
        visit admin_questions_clic_dans_texte_path
      end

      it "recherche dans le libellé ou le nom technique et affiche la recherche en tag" do
        fill_in I18n.t("admin.questions_clic_dans_texte.filtres.rechercher"), with: "feu"
        click_button I18n.t("admin.questions_clic_dans_texte.filtres.lancer_recherche")

        expect(page).to have_content "Autre"
        expect(page).to have_no_content "Trouver le mot"
        expect(page).to have_link I18n.t("admin.questions_clic_dans_texte.filtres.tags.recherche",
                                         valeur: "feu")

        click_link I18n.t("admin.filtres_liste.reinitialiser")
        expect(page).to have_content "Trouver le mot"
      end
    end

    it "affiche le bouton de création à droite du titre" do
      within("#titlebar_right") do
        expect(page).to have_link I18n.t("admin.questions_clic_dans_texte.titre.nouvelle"),
                                  href: new_admin_question_clic_dans_texte_path
      end
    end

    it "affiche le bouton d'import à droite du titre" do
      within("#titlebar_right") do
        expect(page).to have_link(
          I18n.t("admin.questions_clic_dans_texte.titre.importer"),
          href: admin_import_xls_path(
            type: QuestionClicDansTexte::QUESTION_TYPE,
            model: "question",
            redirect_to: admin_questions_clic_dans_texte_path
          )
        )
      end
    end
  end
end

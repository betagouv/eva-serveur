require 'rails_helper'

describe 'Admin - Restitution eva', type: :feature do
  let(:evaluation) { create :evaluation, :eva }
  let!(:partie) { create :partie, situation: situation, evaluation: evaluation }

  before { se_connecter_comme_superadmin }

  describe "fil d'Ariane et titre" do
    let(:situation) { create :situation_inventaire }

    let(:date_partie) { I18n.l(partie.created_at, format: :avec_heure) }

    before do
      partie.update!(created_at: Time.zone.local(2026, 3, 12, 14, 5))
      create :evenement_demarrage, partie: partie
    end

    shared_examples "un fil d'Ariane qui ramène à l'évaluation" do
      it do
        visit admin_restitution_path(partie)

        liens = all("#title_bar .fr-breadcrumb__link").map { |lien| [ lien.text, lien[:href] ] }
        expect(liens).to eq [
          [ I18n.t("active_admin.fil_ariane.accueil"), admin_root_path ],
          [ evaluation.class.model_name.human(count: 2), chemin_liste ],
          [ evaluation.display_name, chemin_evaluation ],
          [ "#{situation.libelle} - #{date_partie}", nil ]
        ]
        expect(page).to have_no_css("#page_title")
        expect(page).to have_css("#main_content h2",
                                 text: "#{situation.libelle} - #{date_partie}")
      end
    end

    context "pour une évaluation EVA" do
      let(:chemin_liste) { admin_evaluations_eva_path }
      let(:chemin_evaluation) { admin_evaluation_eva_path(evaluation) }

      it_behaves_like "un fil d'Ariane qui ramène à l'évaluation"
    end

    context "pour une évaluation EVAPRO" do
      let(:evaluation) { create :evaluation, :evapro }
      let(:chemin_liste) { admin_evaluations_evapro_path }
      let(:chemin_evaluation) { admin_evaluation_evapro_path(evaluation) }

      it_behaves_like "un fil d'Ariane qui ramène à l'évaluation"
    end
  end

  describe 'rapport de la situation controle' do
    let(:situation) { create :situation_controle }
    let!(:evenements) do
      [
        create(:evenement_piece_bien_placee, partie: partie),
        create(:evenement_piece_mal_placee, partie: partie),
        create(:evenement_piece_mal_placee, partie: partie)
      ]
    end

    before { visit admin_restitution_path(partie) }

    it do
      expect(page).to have_content('Pièces Bien Placées 1')
      expect(page).to have_content('Pièces Mal Placées 2')
      expect(page).to have_content('Pièces Non Triées 0')
    end
  end

  describe 'rapport de la situation inventaire' do
    let(:situation) { create :situation_inventaire }
    let!(:evenements) do
      [ create(:evenement_saisie_inventaire, :echec, partie: partie) ]
    end

    before { visit admin_restitution_path(partie) }

    it { expect(page).to have_content('Échec') }

    it 'affiche le nombre d’événements dans les informations générales' do
      within('#informations_generales_sidebar_section') do
        expect(page).to have_content('Nombre D’événements 1')
      end
    end
  end

  describe 'rapport de la situation livraison' do
    let(:situation) { create :situation_livraison }
    let(:bon_choix) { create :choix, :bon }
    let(:question_numeratie) do
      create :question_qcm, nom_technique: 'agenda-entrainement', choix: [ bon_choix ]
    end
    let!(:evenements) do
      [
        create(:evenement_demarrage,
               partie: partie,
               date: Time.zone.local(2019, 10, 9, 10, 1, 20)),
        create(:evenement_affichage_question_qcm,
               partie: partie,
               donnees: { question: question_numeratie.id },
               date: Time.zone.local(2019, 10, 9, 10, 1, 21)),
        create(:evenement_reponse,
               partie: partie,
               donnees: { question: question_numeratie.id, reponse: bon_choix.id },
               date: Time.zone.local(2019, 10, 9, 10, 1, 22))
      ]
    end

    before { visit admin_restitution_path(partie) }

    it { expect(page).to have_content('Nombre De Bonnes Réponses Numératie') }
  end

  describe "suppression d'une partie" do
    let(:situation) { create :situation_inventaire }
    let!(:evenements) do
      [ create(:evenement_saisie_inventaire, :echec, partie: partie) ]
    end

    before { visit admin_restitution_path(partie) }

    it do
      find("#action_items_sidebar_section a[href='#{admin_restitution_path(partie)}']").click

      expect(partie.reload.deleted?).to be true
      expect(evenements.first.reload.deleted?).to be true
      within('#main_content') { expect(page).to have_content 'Roger' }
    end
  end

  describe 'forcer le recalcul de la restitution' do
    let(:situation) { create :situation_inventaire }
    let!(:evenements) do
      [
        create(:evenement_saisie_inventaire, :echec, partie: partie, date: 1.minute.ago),
        create(:evenement_fin_situation, partie: partie, date: 30.seconds.ago)
      ]
    end

    before do
      evaluation.campagne.situations_configurations.create situation: situation
      visit admin_restitution_path(partie)
    end

    it "recalcule les métriques de la partie et la complétude de l'évaluation" do
      partie.update_columns(metriques: {}, competences: {}, competences_de_base: {}, synthese: {})
      evaluation.update_columns(completude: "incomplete")

      chemin_recalcul = recalcule_admin_restitution_path(partie)
      find("#action_items_sidebar_section a[href='#{chemin_recalcul}']").click

      expect(partie.reload.competences).not_to be_empty
      expect(evaluation.reload.completude).to eq "complete"
      expect(page).to have_content(
        'La restitution de la partie et de l’évaluation a été recalculée.'
      )
    end
  end
end

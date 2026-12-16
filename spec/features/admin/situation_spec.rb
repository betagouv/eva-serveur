require 'rails_helper'

describe 'Admin - Situation', type: :feature do
  before { se_connecter_comme_superadmin }

  let!(:tri) { create :situation_tri, libelle: 'Situation Tri' }

  describe 'index' do
    before { visit admin_situations_path }

    it { expect(page).to have_content 'Situation Tri' }

    context "quand on recherche une situation" do
      before do
        create :situation, libelle: 'Situation Inventaire', nom_technique: 'inventaire'
        visit admin_situations_path
        fill_in I18n.t("admin.situations.filtres.rechercher"), with: "tri"
        click_button I18n.t("admin.situations.filtres.lancer_recherche")
      end

      it "affiche seulement les situations correspondantes" do
        expect(page).to have_content 'Situation Tri'
        expect(page).not_to have_content 'Situation Inventaire'
      end

      it "compte seulement les situations correspondantes" do
        expect(page).to have_content I18n.t("admin.situations.index.nombre_situations", count: 1)
      end

      it "affiche la recherche en tag" do
        expect(page).to have_link I18n.t("admin.situations.filtres.tags.recherche", valeur: "tri")
      end

      it "vide la recherche avec le lien de réinitialisation" do
        click_link I18n.t("admin.filtres_liste.reinitialiser")

        expect(page).to have_content 'Situation Inventaire'
      end
    end

    context "quand la recherche ne trouve aucune situation" do
      before do
        fill_in I18n.t("admin.situations.filtres.rechercher"), with: "introuvable"
        click_button I18n.t("admin.situations.filtres.lancer_recherche")
      end

      it "rappelle la saisie" do
        expect(page).to have_content I18n.t("admin.filtres_liste.aucun_resultat.recherche",
                                            recherche: "introuvable")
      end
    end

    it "ouvre la création depuis le bouton de l'en-tête" do
      click_link I18n.t("admin.situations.titre.nouvelle")

      expect(page).to have_current_path new_admin_situation_path
    end

    it "affiche N/A pour les questionnaires non renseignés" do
      within "#referentiel" do
        expect(page).to have_content I18n.t("admin.situations.tableau.non_applicable"),
                                     count: 2
      end
    end
  end

  describe '#show' do
    before { visit admin_situation_path(tri) }

    it { expect(page).to have_content 'Situation Tri' }
  end

  describe 'création' do
    before do
      visit new_admin_situation_path
      fill_in :situation_libelle, with: 'Inventaire'
      fill_in :situation_nom_technique, with: 'inventaire'
    end

    it { expect { click_on 'Créer' }.to(change(Situation, :count)) }
  end
end

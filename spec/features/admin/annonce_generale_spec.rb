require "rails_helper"

describe "Admin - Annonce générale", type: :feature do
  before do
    se_connecter_comme_superadmin
    AnnonceGenerale.create!(texte: "Ancienne maintenance", afficher: false,
                            created_at: Time.zone.local(2026, 1, 10))
    AnnonceGenerale.create!(texte: "Nouvelle version disponible", afficher: true,
                            created_at: Time.zone.local(2026, 3, 10))
  end

  describe "index" do
    before { visit admin_annonce_generales_path }

    it "affiche les annonces de la plus récente à la plus ancienne" do
      expect(page.text.index("Nouvelle version disponible"))
        .to be < page.text.index("Ancienne maintenance")
    end

    it "compte les annonces générales" do
      expect(page).to have_content I18n.t("admin.annonce_generales.index.nombre_annonces",
                                          count: 2)
    end

    it "ouvre la création depuis le bouton de l'en-tête" do
      click_link I18n.t("admin.annonce_generales.titre.nouvelle")

      expect(page).to have_current_path new_admin_annonce_generale_path
    end

    context "quand on recherche une annonce" do
      before do
        fill_in I18n.t("admin.annonce_generales.filtres.rechercher"), with: "maintenance"
        click_button I18n.t("admin.annonce_generales.filtres.lancer_recherche")
      end

      it "affiche seulement les annonces correspondantes" do
        expect(page).to have_content "Ancienne maintenance"
        expect(page).not_to have_content "Nouvelle version disponible"
      end

      it "compte seulement les annonces correspondantes" do
        expect(page).to have_content I18n.t("admin.annonce_generales.index.nombre_annonces",
                                            count: 1)
      end

      it "affiche la recherche en tag" do
        expect(page).to have_link I18n.t("admin.annonce_generales.filtres.tags.recherche",
                                         valeur: "maintenance")
      end
    end

    context "quand la recherche et un filtre ne trouvent aucune annonce" do
      before do
        visit admin_annonce_generales_path(q: { texte_contient: "introuvable",
                                                created_at_gteq: "2026-02-01" })
      end

      it "rappelle la saisie et les filtres sélectionnés" do
        expect(page).to have_content I18n.t(
          "admin.filtres_liste.aucun_resultat.recherche_et_filtres", recherche: "introuvable"
        )
      end
    end

    context "quand on choisit les annonces affichées" do
      let(:oui) { I18n.t("admin.annonce_generales.filtres.affichages.true") }

      before do
        within("#filtre-affichage") { check oui }
        click_button I18n.t("admin.annonce_generales.filtres.lancer_recherche")
      end

      it "affiche seulement les annonces affichées" do
        expect(page).to have_content "Nouvelle version disponible"
        expect(page).not_to have_content "Ancienne maintenance"
      end

      it "affiche l'affichage en tag" do
        expect(page).to have_link I18n.t("admin.annonce_generales.filtres.tags.affichage",
                                         valeur: oui)
      end

      it "retire tous les filtres avec le lien de réinitialisation" do
        click_link I18n.t("admin.filtres_liste.reinitialiser")

        expect(page).to have_content "Ancienne maintenance"
      end
    end

    context "quand on choisit les annonces non affichées" do
      let(:non) { I18n.t("admin.annonce_generales.filtres.affichages.false") }

      before do
        within("#filtre-affichage") { check non }
        click_button I18n.t("admin.annonce_generales.filtres.lancer_recherche")
      end

      it "affiche seulement les annonces non affichées" do
        expect(page).to have_content "Ancienne maintenance"
        expect(page).not_to have_content "Nouvelle version disponible"
      end
    end

    context "quand on choisit une période" do
      before do
        fill_in I18n.t("admin.date_depuis"), with: "2026-02-01"
        click_button I18n.t("admin.annonce_generales.filtres.lancer_recherche")
      end

      it "affiche seulement les annonces créées pendant la période" do
        expect(page).to have_content "Nouvelle version disponible"
        expect(page).not_to have_content "Ancienne maintenance"
      end
    end
  end
end

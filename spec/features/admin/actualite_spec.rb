require "rails_helper"

describe "Admin - Actualité", type: :feature do
  before do
    se_connecter_comme_superadmin
    create :actualite, titre: "Congés d'été", contenu: "Fermeture estivale", categorie: :assistance,
                       created_at: Time.zone.local(2026, 1, 10)
    create :actualite, titre: "Nouvelle interface", contenu: "Sécurité renforcée",
                       categorie: :evolution, created_at: Time.zone.local(2026, 3, 10)
  end

  describe "index" do
    before { visit admin_actualites_path }

    it "affiche le titre de la page" do
      expect(page).to have_css("h1#page_title", text: Actualite.model_name.human(count: 2))
    end

    it "affiche les actualités en cartes DSFR cliquables" do
      expect(page).to have_css(".fr-card.fr-enlarge-link", text: "Congés d'été")
    end

    it "titre les cartes en h2, sous le titre de la page" do
      expect(page).to have_css("h2.fr-card__title", count: 2)
    end

    it "affiche le badge de catégorie avec sa couleur" do
      expect(page).to have_css(".fr-badge.fr-badge--pink-macaron", text: I18n.t(
        "activerecord.attributes.actualite.categories.assistance"
      ))
    end

    it "compte les actualités" do
      expect(page).to have_content I18n.t("admin.actualites.index.nombre_actualites", count: 2)
    end

    it "ouvre la création depuis le bouton de l'en-tête" do
      click_link I18n.t("active_admin.resources.actualite.new_model")

      expect(page).to have_current_path new_admin_actualite_path
    end

    context "quand on recherche une actualité" do
      before do
        fill_in I18n.t("admin.actualites.filtres.rechercher"), with: "securite"
        click_button I18n.t("admin.actualites.filtres.lancer_recherche")
      end

      it "affiche seulement les actualités dont le titre ou le contenu contient la saisie" do
        expect(page).to have_content "Nouvelle interface"
        expect(page).not_to have_content "Congés d'été"
      end

      it "compte seulement les actualités correspondantes" do
        expect(page).to have_content I18n.t("admin.actualites.index.nombre_actualites", count: 1)
      end

      it "affiche la recherche en tag" do
        expect(page).to have_link I18n.t("admin.actualites.filtres.tags.recherche",
                                         valeur: "securite")
      end

      it "retire tous les filtres avec le lien de réinitialisation" do
        click_link I18n.t("admin.filtres_liste.reinitialiser")

        expect(page).to have_content "Congés d'été"
      end
    end

    context "quand la recherche ne trouve aucune actualité" do
      before do
        fill_in I18n.t("admin.actualites.filtres.rechercher"), with: "introuvable"
        click_button I18n.t("admin.actualites.filtres.lancer_recherche")
      end

      it "rappelle la saisie à la place du compteur" do
        expect(page).to have_content I18n.t("admin.filtres_liste.aucun_resultat.recherche",
                                            recherche: "introuvable")
        expect(page).not_to have_content I18n.t("admin.actualites.index.nombre_actualites",
                                                count: 0)
      end
    end

    context "quand on choisit une période" do
      before do
        fill_in I18n.t("admin.date_depuis"), with: "2026-02-01"
        click_button I18n.t("admin.actualites.filtres.lancer_recherche")
      end

      it "affiche seulement les actualités créées pendant la période" do
        expect(page).to have_content "Nouvelle interface"
        expect(page).not_to have_content "Congés d'été"
      end

      it "retire le filtre en supprimant son tag" do
        click_link I18n.t("admin.actualites.filtres.tags.depuis",
                          valeur: I18n.l(Date.new(2026, 2, 1), format: :short))

        expect(page).to have_content "Congés d'été"
      end
    end
  end

  describe "index sans actualité" do
    before do
      Actualite.delete_all
      visit admin_actualites_path
    end

    it "indique qu'il n'y a aucun résultat à la place du compteur" do
      expect(page).to have_content I18n.t("admin.actualites.index.aucun_resultat")
      expect(page).not_to have_content I18n.t("admin.actualites.index.nombre_actualites",
                                              count: 0)
    end
  end

  describe "pagination" do
    before do
      create_list :actualite, 11
      visit admin_actualites_path
    end

    it "affiche 12 actualités par page" do
      expect(page).to have_css(".fr-card", count: 12)
    end

    it "affiche la suite sur la page 2" do
      visit admin_actualites_path(page: 2)

      expect(page).to have_css(".fr-card", count: 1)
    end
  end
end

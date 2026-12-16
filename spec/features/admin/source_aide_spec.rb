require "rails_helper"

describe "Admin - Source d'aide", type: :feature do
  before do
    se_connecter_comme_superadmin
    create :source_aide, titre: "Guide de démarrage", categorie: :prise_en_main
    create :source_aide, titre: "Restituer une session", categorie: :animer_restituer
  end

  describe "index" do
    before { visit admin_source_aides_path }

    it "compte les sources d'aide" do
      expect(page).to have_content I18n.t("admin.source_aides.index.nombre_sources_aide", count: 2)
    end

    it "ouvre la création depuis le bouton de l'en-tête" do
      click_link I18n.t("admin.source_aides.titre.nouvelle")

      expect(page).to have_current_path new_admin_source_aide_path
    end

    context "quand on recherche une source d'aide" do
      before do
        fill_in I18n.t("admin.source_aides.filtres.rechercher"), with: "guide"
        click_button I18n.t("admin.source_aides.filtres.lancer_recherche")
      end

      it "affiche seulement les sources correspondantes" do
        expect(page).to have_content "Guide de démarrage"
        expect(page).not_to have_content "Restituer une session"
      end

      it "compte seulement les sources correspondantes" do
        expect(page).to have_content I18n.t("admin.source_aides.index.nombre_sources_aide",
                                            count: 1)
      end

      it "affiche la recherche en tag" do
        expect(page).to have_link I18n.t("admin.source_aides.filtres.tags.recherche",
                                         valeur: "guide")
      end
    end

    context "quand on choisit une catégorie" do
      let(:animer_restituer) do
        I18n.t("activerecord.attributes.source_aide.categories.animer_restituer")
      end

      before do
        check animer_restituer
        click_button I18n.t("admin.source_aides.filtres.lancer_recherche")
      end

      it "affiche seulement les sources de cette catégorie" do
        expect(page).to have_content "Restituer une session"
        expect(page).not_to have_content "Guide de démarrage"
      end

      it "affiche la catégorie en tag" do
        expect(page).to have_link I18n.t("admin.source_aides.filtres.tags.categorie",
                                         valeur: animer_restituer)
      end

      it "retire tous les filtres avec le lien de réinitialisation" do
        click_link I18n.t("admin.filtres_liste.reinitialiser")

        expect(page).to have_content "Guide de démarrage"
      end
    end

    context "quand la recherche et une catégorie ne trouvent aucune source d'aide" do
      before do
        visit admin_source_aides_path(q: { titre_ou_description_contient: "guide",
                                           categorie_in: [ "animer_restituer" ] })
      end

      it "rappelle la saisie et les filtres sélectionnés" do
        expect(page).to have_content I18n.t(
          "admin.filtres_liste.aucun_resultat.recherche_et_filtres", recherche: "guide"
        )
      end
    end
  end
end

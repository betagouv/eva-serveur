require "rails_helper"

describe "Admin - Opco", type: :feature do
  let!(:opco) { create(:opco, nom: "Mon OPCO") }
  let!(:parcours_type) { create(:parcours_type, libelle: "Parcours visible") }
  let!(:opco_parcours_type) {
 create(:opco_parcours_type, opco: opco, parcours_type: parcours_type) }

  context "en tant que superadmin" do
    let(:compte_superadmin) { create(:compte_superadmin) }

    before { connecte(compte_superadmin) }

    describe "index" do
      let!(:opco_non_financeur) { create(:opco, nom: "Opco Santé", financeur: false) }

      before { visit admin_opcos_path }

      it "affiche le titre de la page" do
        expect(page).to have_css("h2#page_title", text: Opco.model_name.human(count: 2))
      end

      it "affiche les opérateurs dans le tableau du DSFR" do
        expect(page).to have_css(".fr-table table", text: "Mon OPCO")
      end

      it "compte les opérateurs de compétences" do
        expect(page).to have_content I18n.t("admin.opcos.index.nombre_opcos", count: 2)
      end

      it "ouvre la création depuis le bouton de l'en-tête" do
        click_link I18n.t("admin.opcos.titre.nouveau")

        expect(page).to have_current_path new_admin_opco_path
      end

      context "quand on recherche un opérateur" do
        before do
          fill_in I18n.t("admin.opcos.filtres.rechercher"), with: "sante"
          click_button I18n.t("admin.opcos.filtres.lancer_recherche")
        end

        it "affiche seulement les opérateurs dont le nom contient la saisie" do
          expect(page).to have_content "Opco Santé"
          expect(page).not_to have_content "Mon OPCO"
        end

        it "compte seulement les opérateurs correspondants" do
          expect(page).to have_content I18n.t("admin.opcos.index.nombre_opcos", count: 1)
        end

        it "affiche la recherche en tag" do
          expect(page).to have_link I18n.t("admin.opcos.filtres.tags.recherche", valeur: "sante")
        end
      end

      context "quand la recherche ne trouve aucun opérateur" do
        before do
          fill_in I18n.t("admin.opcos.filtres.rechercher"), with: "introuvable"
          click_button I18n.t("admin.opcos.filtres.lancer_recherche")
        end

        it "rappelle la saisie à la place des lignes" do
          expect(page).to have_content I18n.t("admin.filtres_liste.aucun_resultat.recherche",
                                              recherche: "introuvable")
        end
      end

      context "quand on choisit les opérateurs financeurs" do
        let(:oui) { I18n.t("admin.opcos.filtres.financeurs.true") }

        before do
          within("#filtre-financeur") { check oui }
          click_button I18n.t("admin.opcos.filtres.lancer_recherche")
        end

        it "affiche seulement les opérateurs financeurs" do
          expect(page).to have_content "Mon OPCO"
          expect(page).not_to have_content "Opco Santé"
        end

        it "affiche le financeur en tag" do
          expect(page).to have_link I18n.t("admin.opcos.filtres.tags.financeur", valeur: oui)
        end

        it "retire le filtre en supprimant son tag" do
          click_link I18n.t("admin.opcos.filtres.tags.financeur", valeur: oui)

          expect(page).to have_content "Opco Santé"
        end

        it "retire tous les filtres avec le lien de réinitialisation" do
          click_link I18n.t("admin.filtres_liste.reinitialiser")

          expect(page).to have_content "Opco Santé"
        end
      end

      context "quand on choisit les opérateurs non financeurs" do
        before do
          within("#filtre-financeur") { check I18n.t("admin.opcos.filtres.financeurs.false") }
          click_button I18n.t("admin.opcos.filtres.lancer_recherche")
        end

        it "affiche seulement les opérateurs non financeurs" do
          expect(page).to have_content "Opco Santé"
          expect(page).not_to have_content "Mon OPCO"
        end
      end
    end

    it "affiche les parcours types associés dans le détail d'un opco" do
      visit admin_opco_path(opco)

      expect(page).to have_content("Parcours types associés")
      expect(page).to have_link(parcours_type.libelle)
    end

    it "affiche la section de gestion des parcours types dans le formulaire opco" do
      visit edit_admin_opco_path(opco)

      expect(page).to have_content("Ajouter des parcours types")
      expect(page).to have_content("Ajouter un parcours type")
    end
  end

  context "en tant que chargé de mission régionale" do
    let(:compte_cmr) { create(:compte_charge_mission_regionale, :structure_avec_admin) }

    before { connecte(compte_cmr) }

    it "n'affiche pas la liste des parcours types dans le détail d'un opco" do
      visit admin_opco_path(opco)

      expect(page).to have_content(opco.nom)
      expect(page).not_to have_content("Parcours types associés")
      expect(page).not_to have_link(parcours_type.libelle)
    end

    it "n'a pas accès au formulaire de modification opco" do
      visit edit_admin_opco_path(opco)

      expect(page).to have_content("Vous n'êtes pas autorisé à exécuter cette action")
      expect(page).not_to have_content("Ajouter des parcours types")
    end
  end
end

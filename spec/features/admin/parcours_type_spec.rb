require 'rails_helper'

describe 'Admin - Parcours type', type: :feature do
  before { se_connecter_comme_superadmin }

  describe 'index' do
    before do
      create :parcours_type, libelle: 'Parcours type #1'
      create :parcours_type, libelle: 'Parcours type #2'
      visit admin_parcours_type_index_path
    end

    it do
      expect(page).to have_content 'Parcours type #1'
      expect(page).to have_content 'Parcours type #2'
    end

    it "affiche le titre de la page" do
      expect(page).to have_css("h2#page_title", text: ParcoursType.model_name.human(count: 2))
    end

    it "affiche les parcours type dans le tableau du DSFR" do
      expect(page).to have_css(".fr-table table", text: "Parcours type #1")
    end

    it "ne propose pas de trier par libellé" do
      expect(page).not_to have_link I18n.t("components.tableau.trier",
                                           colonne: ParcoursType.human_attribute_name(:libelle))
    end

    it "ne propose pas de trier par nom technique" do
      expect(page).not_to have_link I18n.t(
        "components.tableau.trier", colonne: ParcoursType.human_attribute_name(:nom_technique)
      )
    end

    it "propose de trier par type de programme" do
      expect(page).to have_link I18n.t(
        "components.tableau.trier", colonne: ParcoursType.human_attribute_name(:type_de_programme)
      )
    end
  end

  describe "filtres de l'index" do
    before do
      create :parcours_type, libelle: "Évaluation sécurité", type_de_programme: :diagnostic,
                             created_at: Time.zone.local(2026, 1, 10)
      create :parcours_type, libelle: "Livraison", nom_technique: "livraison",
                             type_de_programme: :positionnement,
                             created_at: Time.zone.local(2026, 3, 10)
      visit admin_parcours_type_index_path
    end

    it "compte les parcours type" do
      expect(page).to have_content I18n.t("admin.parcours_type.index.nombre_parcours_type",
                                          count: 2)
    end

    it "ouvre la création depuis le bouton de l'en-tête" do
      click_link I18n.t("admin.parcours_type.titre.nouveau")

      expect(page).to have_current_path new_admin_parcours_type_path
    end

    it "affiche le type de programme en badge bleu" do
      expect(page).to have_css(".fr-badge.fr-badge--blue-cumulus", text: I18n.t(
        "activerecord.attributes.parcours_type.types_de_programme.positionnement"
      ))
    end

    context "quand on recherche un parcours type" do
      before do
        fill_in I18n.t("admin.parcours_type.filtres.rechercher"), with: "securite"
        click_button I18n.t("admin.parcours_type.filtres.lancer_recherche")
      end

      it "affiche seulement les parcours type correspondants" do
        expect(page).to have_content "Évaluation sécurité"
        expect(page).not_to have_content "Livraison"
      end

      it "compte seulement les parcours type correspondants" do
        expect(page).to have_content I18n.t("admin.parcours_type.index.nombre_parcours_type",
                                            count: 1)
      end

      it "affiche la recherche en tag" do
        expect(page).to have_link I18n.t("admin.parcours_type.filtres.tags.recherche",
                                         valeur: "securite")
      end
    end

    context "quand on choisit le type de programme Positionnement" do
      let(:positionnement) do
        I18n.t("activerecord.attributes.parcours_type.types_de_programme.positionnement")
      end

      before do
        within("#filtre-type-de-programme") { check positionnement }
        click_button I18n.t("admin.parcours_type.filtres.lancer_recherche")
      end

      it "affiche seulement les parcours type de ce programme" do
        expect(page).to have_content "Livraison"
        expect(page).not_to have_content "Évaluation sécurité"
      end

      it "affiche le type de programme en tag" do
        expect(page).to have_link I18n.t("admin.parcours_type.filtres.tags.type_de_programme",
                                         valeur: positionnement)
      end

      it "retire le filtre en supprimant son tag" do
        click_link I18n.t("admin.parcours_type.filtres.tags.type_de_programme",
                          valeur: positionnement)

        expect(page).to have_content "Évaluation sécurité"
      end

      it "retire tous les filtres avec le lien de réinitialisation" do
        click_link I18n.t("admin.filtres_liste.reinitialiser")

        expect(page).to have_content "Évaluation sécurité"
      end
    end

    context "quand les filtres ne trouvent aucun parcours type" do
      before do
        visit admin_parcours_type_index_path(q: { type_de_programme_in: [ "positionnement" ],
                                                  created_at_lteq: "2026-02-01" })
      end

      it "renvoie aux filtres sélectionnés" do
        expect(page).to have_content I18n.t("admin.filtres_liste.aucun_resultat.filtres")
      end
    end

    context "quand on choisit une période" do
      before do
        fill_in I18n.t("admin.date_depuis"), with: "2026-02-01"
        click_button I18n.t("admin.parcours_type.filtres.lancer_recherche")
      end

      it "affiche seulement les parcours type créés pendant la période" do
        expect(page).to have_content "Livraison"
        expect(page).not_to have_content "Évaluation sécurité"
      end
    end
  end

  describe 'création' do
    before do
      visit new_admin_parcours_type_path
      fill_in :parcours_type_libelle, with: 'Parcours complet'
      fill_in :parcours_type_nom_technique, with: 'complet'
      fill_in :parcours_type_duree_moyenne, with: '1 heure'
      fill_in :parcours_type_description, with: 'Ma description'
    end

    it do
      expect { click_on 'Créer' }.to(change(ParcoursType, :count))
      expect(ParcoursType.last.description).to eq('Ma description')
    end
  end
end

require 'rails_helper'

describe "Admin - Fil d'Ariane", type: :feature do
  let(:compte) { create :compte, role: 'superadmin' }

  before { connecte(compte) }

  context "sur le tableau de bord" do
    it "n'affiche pas de fil d'Ariane" do
      visit admin_root_path

      expect(page).to have_no_css(".fr-breadcrumb")
      expect(page).to have_no_css(".breadcrumb")
    end
  end

  context "sur une liste" do
    it "affiche Accueil puis la page courante dans le fil d'Ariane DSFR au-dessus du titre" do
      visit admin_campagnes_path

      expect(page).to have_no_css(".breadcrumb")
      expect(page).to have_css("#title_bar .fr-breadcrumb + #page_title")
      expect(page).to have_link(I18n.t("active_admin.fil_ariane.accueil"),
                                href: admin_root_path, class: "fr-breadcrumb__link")
      expect(page).to have_css(".fr-breadcrumb__link[aria-current]",
                               text: Campagne.model_name.human(count: 2))
    end
  end

  context "sur une fiche" do
    let(:beneficiaire) { create :beneficiaire }

    it "affiche la liste parente puis l'objet courant" do
      visit admin_beneficiaire_path(beneficiaire)

      expect(page).to have_link(I18n.t("active_admin.fil_ariane.accueil"),
                                href: admin_root_path, class: "fr-breadcrumb__link")
      expect(page).to have_link(Beneficiaire.model_name.human(count: 2),
                                href: admin_beneficiaires_path, class: "fr-breadcrumb__link")
      expect(page).to have_css(".fr-breadcrumb__link[aria-current]",
                               text: beneficiaire.display_name)
    end
  end

  context "sur une page qui affiche son propre titre" do
    it "garde le fil d'Ariane sans le titre ActiveAdmin sur une fiche" do
      actualite = create :actualite, titre: "Nouveautés"

      visit admin_actualite_path(actualite)

      expect(page).to have_no_css("#page_title")
      expect(page).to have_link(Actualite.model_name.human(count: 2),
                                href: admin_actualites_path, class: "fr-breadcrumb__link")
    end

    it "garde le fil d'Ariane sans le titre ActiveAdmin sur un formulaire" do
      campagne = create :campagne

      visit edit_admin_campagne_path(campagne)

      expect(page).to have_no_css("#page_title")
      expect(page).to have_link(Campagne.model_name.human(count: 2),
                                href: admin_campagnes_path, class: "fr-breadcrumb__link")
    end
  end
end

require "rails_helper"

describe "Admin - Titres du contenu", type: :feature do
  let(:compte) { create :compte_superadmin }

  before { connecte(compte) }

  it "titre les blocs d'une structure en h2, sous le titre de la page" do
    visit admin_structure_locale_path(compte.structure)

    expect(page).to have_css("#bloc-membres h2", text: I18n.t("admin.structures.membres.titre"))
    expect(page).to have_css(".bloc-mes-campagnes h2")
    expect(page).to have_css("#bloc-statistiques h2",
                             text: I18n.t("admin.structures.statistiques.titre"))
  end

  it "titre les rubriques de l'aide en h2, et le support en h3" do
    source_aide = create :source_aide

    visit admin_aide_path

    expect(page).to have_css("h2#aide_contact", text: I18n.t("admin.aide.contact.titre"))
    expect(page).to have_css(".support__titre h3", text: I18n.t("admin.aide.contact.support.titre"))
    expect(page).to have_css("h2##{source_aide.categorie}")
  end

it "titre en h2 la demande de confirmation de l'adresse email" do
  compte.update_column(:confirmed_at, nil)

  visit admin_compte_path(compte)

  expect(page).to have_css("h2.banner__titre",
                           text: I18n.t("components.prise_en_main.etapes.confirmation_email.titre"))
end

it "titre en h3 l'étape de prise en main, sous le message de bienvenue en h2" do
  compte.update(mode_tutoriel: true)

  visit admin_path

  expect(page).to have_css(".carte__titres h3")
end

it "titre en h3 le test de la campagne et les autorisations d'une campagne privée" do
  campagne = create :campagne, compte: compte, privee: true

  visit admin_campagne_path(campagne)

  expect(page).to have_css(".card__banner--green h3")
  expect(page).to have_css("#acces_prives_sidebar_section h3")
end
end

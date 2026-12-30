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
end

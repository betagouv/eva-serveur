require "rails_helper"

describe SourceAides::FiltresActifs do
  it "n'a aucun filtre sans paramètre de recherche" do
    expect(described_class.new(nil).filtres).to be_empty
  end

  it "décrit la recherche" do
    filtres = described_class.new({ "titre_ou_description_contient" => "guide" }).filtres

    expect(filtres.map(&:libelle))
      .to eq [ I18n.t("admin.source_aides.filtres.tags.recherche", valeur: "guide") ]
  end

  it "décrit chaque catégorie choisie par sa traduction" do
    q = { "categorie_in" => %w[prise_en_main presenter_eva] }
    filtres = described_class.new(q).filtres

    expect(filtres.map(&:libelle)).to eq [
      I18n.t("admin.source_aides.filtres.tags.categorie",
             valeur: I18n.t("activerecord.attributes.source_aide.categories.prise_en_main")),
      I18n.t("admin.source_aides.filtres.tags.categorie",
             valeur: I18n.t("activerecord.attributes.source_aide.categories.presenter_eva"))
    ]
  end
end

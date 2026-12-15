require "rails_helper"

describe Opcos::FiltresActifs do
  it "n'a aucun filtre sans paramètre de recherche" do
    expect(described_class.new(nil).filtres).to be_empty
  end

  it "décrit la recherche" do
    filtres = described_class.new({ "nom_contient" => "santé" }).filtres

    expect(filtres.map(&:libelle))
      .to eq [ I18n.t("admin.opcos.filtres.tags.recherche", valeur: "santé") ]
  end

  it "décrit chaque valeur de financeur choisie par sa traduction" do
    filtres = described_class.new({ "financeur_in" => %w[true false] }).filtres

    expect(filtres.map(&:libelle)).to eq [
      I18n.t("admin.opcos.filtres.tags.financeur",
             valeur: I18n.t("admin.opcos.filtres.financeurs.true")),
      I18n.t("admin.opcos.filtres.tags.financeur",
             valeur: I18n.t("admin.opcos.filtres.financeurs.false"))
    ]
  end
end

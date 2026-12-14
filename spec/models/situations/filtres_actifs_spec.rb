require "rails_helper"

describe Situations::FiltresActifs do
  it "n'a aucun filtre sans paramètre de recherche" do
    expect(described_class.new(nil).filtres).to be_empty
  end

  it "décrit la recherche" do
    q = { "libelle_nom_technique_ou_description_contient" => "tri" }
    filtres = described_class.new(q).filtres

    expect(filtres.map(&:libelle))
      .to eq [ I18n.t("admin.situations.filtres.tags.recherche", valeur: "tri") ]
  end
end

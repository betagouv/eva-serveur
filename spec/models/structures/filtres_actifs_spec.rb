require "rails_helper"

describe Structures::FiltresActifs do
  def libelles(q)
    described_class.new(q).filtres.map(&:libelle)
  end

  it "n'a aucun filtre sans paramètre de recherche" do
    expect(libelles(nil)).to be_empty
  end

  it "décrit la recherche par nom" do
    expect(libelles({ "nom_contains_unaccent" => "lyon" }))
      .to eq [ I18n.t("admin.structures.filtres.tags.recherche", valeur: "lyon") ]
  end

  it "décrit le type de structure par sa traduction" do
    expect(libelles({ "type_structure_eq" => "mission_locale" })).to eq [
      I18n.t("admin.structures.filtres.tags.type_structure",
             valeur: I18n.t("activerecord.attributes.structure.type_structure.mission_locale"))
    ]
  end

  it "décrit l'usage par sa traduction" do
    expect(libelles({ "usage_in" => [ AvecUsage::USAGE_EVAPRO ] })).to eq [
      I18n.t("admin.structures.filtres.tags.usage",
             valeur: I18n.t("activerecord.attributes.structure.usage.evapro"))
    ]
  end

  it "décrit la région par son nom" do
    expect(libelles({ "region_in" => [ "Grand Est" ] }))
      .to eq [ I18n.t("admin.structures.filtres.tags.region", valeur: "Grand Est") ]
  end

  it "retire une seule région de la recherche avec son tag" do
    filtre = described_class.new({ "region_in" => [ "Grand Est", "Bretagne" ] }).filtres.first

    expect(filtre.q).to eq({ "region_in" => [ "Bretagne" ] })
  end

  it "décrit la période de création" do
    q = { "created_at_gteq" => "2025-01-01", "created_at_lteq" => "2025-12-31" }
    expect(libelles(q)).to eq [
      I18n.t("admin.structures.filtres.tags.depuis", valeur: "01/01/2025"),
      I18n.t("admin.structures.filtres.tags.avant", valeur: "31/12/2025")
    ]
  end

  describe "statistique choisie" do
    it "la décrit par un tag qui retire la statistique" do
      filtre = described_class.new({}, statistique: "inactives").filtres.sole

      expect(filtre.libelle).to eq I18n.t(
        "admin.structures.filtres.tags.statistiques",
        valeur: I18n.t("admin.structures.filtres.statistiques.inactives")
      )
      expect(filtre.q).to eq({})
      expect(filtre.parametres_retires).to eq [ "scope" ]
    end

    it "n'ajoute pas de tag pour Tout" do
      expect(described_class.new({}, statistique: "all").filtres).to be_empty
    end
  end
end

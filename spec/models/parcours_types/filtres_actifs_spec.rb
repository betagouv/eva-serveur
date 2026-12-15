require "rails_helper"

describe ParcoursTypes::FiltresActifs do
  it "n'a aucun filtre sans paramètre de recherche" do
    expect(described_class.new(nil).filtres).to be_empty
  end

  it "décrit la recherche" do
    q = { "libelle_nom_technique_ou_description_contient" => "sécurité" }
    filtres = described_class.new(q).filtres

    expect(filtres.map(&:libelle))
      .to eq [ I18n.t("admin.parcours_type.filtres.tags.recherche", valeur: "sécurité") ]
  end

  it "décrit chaque type de programme choisi par sa traduction" do
    q = { "type_de_programme_in" => %w[diagnostic positionnement] }
    types = "activerecord.attributes.parcours_type.types_de_programme"

    expect(described_class.new(q).filtres.map(&:libelle)).to eq [
      I18n.t("admin.parcours_type.filtres.tags.type_de_programme",
             valeur: I18n.t("#{types}.diagnostic")),
      I18n.t("admin.parcours_type.filtres.tags.type_de_programme",
             valeur: I18n.t("#{types}.positionnement"))
    ]
  end

  it "décrit la période de création" do
    depuis = I18n.l(Date.new(2026, 1, 15), format: :short)
    avant = I18n.l(Date.new(2026, 2, 1), format: :short)
    q = { "created_at_gteq" => "2026-01-15", "created_at_lteq" => "2026-02-01" }

    expect(described_class.new(q).filtres.map(&:libelle)).to eq [
      I18n.t("admin.parcours_type.filtres.tags.depuis", valeur: depuis),
      I18n.t("admin.parcours_type.filtres.tags.avant", valeur: avant)
    ]
  end
end

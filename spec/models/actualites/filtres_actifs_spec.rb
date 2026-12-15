require "rails_helper"

describe Actualites::FiltresActifs do
  it "n'a aucun filtre sans paramètre de recherche" do
    expect(described_class.new(nil).filtres).to be_empty
  end

  it "décrit la recherche" do
    filtres = described_class.new({ "titre_ou_contenu_contient" => "sécurité" }).filtres

    expect(filtres.map(&:libelle))
      .to eq [ I18n.t("admin.actualites.filtres.tags.recherche", valeur: "sécurité") ]
  end

  it "décrit la période de création" do
    depuis = I18n.l(Date.new(2026, 1, 15), format: :short)
    avant = I18n.l(Date.new(2026, 2, 1), format: :short)
    q = { "created_at_gteq" => "2026-01-15", "created_at_lteq" => "2026-02-01" }

    expect(described_class.new(q).filtres.map(&:libelle)).to eq [
      I18n.t("admin.actualites.filtres.tags.depuis", valeur: depuis),
      I18n.t("admin.actualites.filtres.tags.avant", valeur: avant)
    ]
  end
end

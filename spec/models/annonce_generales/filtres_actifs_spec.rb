require "rails_helper"

describe AnnonceGenerales::FiltresActifs do
  it "n'a aucun filtre sans paramètre de recherche" do
    expect(described_class.new(nil).filtres).to be_empty
  end

  it "décrit la recherche" do
    filtres = described_class.new({ "texte_contient" => "maintenance" }).filtres

    expect(filtres.map(&:libelle))
      .to eq [ I18n.t("admin.annonce_generales.filtres.tags.recherche", valeur: "maintenance") ]
  end

  it "décrit chaque affichage choisi par sa traduction" do
    filtres = described_class.new({ "afficher_in" => %w[true false] }).filtres

    expect(filtres.map(&:libelle)).to eq [
      I18n.t("admin.annonce_generales.filtres.tags.affichage",
             valeur: I18n.t("admin.annonce_generales.filtres.affichages.true")),
      I18n.t("admin.annonce_generales.filtres.tags.affichage",
             valeur: I18n.t("admin.annonce_generales.filtres.affichages.false"))
    ]
  end

  it "décrit la période de création" do
    depuis = I18n.l(Date.new(2026, 1, 15), format: :short)
    avant = I18n.l(Date.new(2026, 2, 1), format: :short)
    q = { "created_at_gteq" => "2026-01-15", "created_at_lteq" => "2026-02-01" }

    expect(described_class.new(q).filtres.map(&:libelle)).to eq [
      I18n.t("admin.annonce_generales.filtres.tags.depuis", valeur: depuis),
      I18n.t("admin.annonce_generales.filtres.tags.avant", valeur: avant)
    ]
  end
end

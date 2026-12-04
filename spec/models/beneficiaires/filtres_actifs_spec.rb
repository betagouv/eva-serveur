require "rails_helper"

describe Beneficiaires::FiltresActifs do
  let(:campagne) { create :campagne, libelle: "Parcours complet" }

  let(:structure) { create :structure_locale, nom: "Mission locale Lyon" }

  def filtres(q)
    described_class.new(q, campagnes: Campagne.all, structures: Structure.all).filtres
  end

  it "n'a aucun filtre sans paramètre de recherche" do
    expect(filtres(nil)).to be_empty
  end

  it "ignore les valeurs vides" do
    expect(filtres({ "nom_ou_code_contient" => "", "statut_suivi_in" => [ "" ] })).to be_empty
  end

  it "décrit la recherche par nom" do
    expect(filtres({ "nom_ou_code_contient" => "Laure" }).map(&:libelle))
      .to eq [ I18n.t("admin.beneficiaires.filtres.tags.recherche", valeur: "Laure") ]
  end

  it "décrit la campagne par son libellé" do
    expect(filtres({ "evaluations_campagne_id_eq" => campagne.id.to_s }).map(&:libelle))
      .to eq [ I18n.t("admin.beneficiaires.filtres.tags.campagne", valeur: "Parcours complet") ]
  end

  it "ignore une campagne hors des campagnes accessibles" do
    filtres = described_class.new({ "evaluations_campagne_id_eq" => campagne.id.to_s },
                                  campagnes: Campagne.none, structures: Structure.none).filtres
    expect(filtres).to be_empty
  end

  it "décrit la structure par son nom" do
    q = { "evaluations_campagne_compte_structure_id_eq" => structure.id.to_s }

    expect(filtres(q).map(&:libelle))
      .to eq [ I18n.t("admin.beneficiaires.filtres.tags.structure", valeur: "Mission locale Lyon") ]
  end

  it "ignore une structure hors des structures accessibles" do
    filtres = described_class.new({ "evaluations_campagne_compte_structure_id_eq" => structure.id },
                                  campagnes: Campagne.none, structures: Structure.none).filtres
    expect(filtres).to be_empty
  end

  it "décrit chaque statut de suivi par un filtre qui ne retire que lui" do
    q = { "statut_suivi_in" => %w[reporte pas_de_suite], "nom_ou_code_contient" => "Laure" }

    reporte = filtres(q).find { _1.libelle.include?(I18n.t("statut_suivi.reporte")) }

    libelle = I18n.t("statut_suivi.reporte")
    expect(reporte.libelle).to eq I18n.t("admin.beneficiaires.filtres.tags.suivi", valeur: libelle)
    expect(reporte.q).to eq({ "statut_suivi_in" => %w[pas_de_suite],
                              "nom_ou_code_contient" => "Laure" })
  end

  it "décrit la période avec des dates au format jj/mm/aaaa" do
    q = { "created_at_gteq" => "2025-01-01", "created_at_lteq" => "2025-12-31" }

    expect(filtres(q).map(&:libelle)).to eq [
      I18n.t("admin.beneficiaires.filtres.tags.depuis", valeur: "01/01/2025"),
      I18n.t("admin.beneficiaires.filtres.tags.avant", valeur: "31/12/2025")
    ]
  end

  it "retire le filtre de la recherche restante" do
    q = { "nom_ou_code_contient" => "Laure", "created_at_gteq" => "2025-01-01" }

    expect(filtres(q).first.q).to eq({ "created_at_gteq" => "2025-01-01" })
  end
end

require "rails_helper"

describe Campagnes::FiltresActifs do
  let(:compte) { create :compte_admin, prenom: "Andrée", nom: "Admin" }
  let(:structure) { create :structure_locale, nom: "Mission locale Lyon" }

  def filtres(q, comptes: Compte.all, structures: Structure.all)
    described_class.new(q, comptes: comptes, structures: structures).filtres
  end

  it "n'a aucun filtre sans paramètre de recherche" do
    expect(filtres(nil)).to be_empty
  end

  it "décrit la recherche par libellé ou code" do
    expect(filtres({ "libelle_ou_code_contient" => "posi" }).map(&:libelle))
      .to eq [ I18n.t("admin.campagnes.filtres.tags.recherche", valeur: "posi") ]
  end

  it "décrit le compte par son nom affiché" do
    expect(filtres({ "compte_id_eq" => compte.id.to_s }).map(&:libelle))
      .to eq [ I18n.t("admin.campagnes.filtres.tags.compte", valeur: compte.display_name) ]
  end

  it "ignore un compte hors des comptes accessibles" do
    expect(filtres({ "compte_id_eq" => compte.id.to_s }, comptes: Compte.none)).to be_empty
  end

  it "décrit la structure par son nom" do
    expect(filtres({ "compte_structure_id_eq" => structure.id.to_s }).map(&:libelle))
      .to eq [ I18n.t("admin.campagnes.filtres.tags.structure", valeur: "Mission locale Lyon") ]
  end

  it "décrit la période et retire chaque date indépendamment" do
    q = { "created_at_gteq" => "2025-01-01", "created_at_lteq" => "2025-12-31" }

    depuis, avant = filtres(q)
    expect(depuis.libelle).to eq I18n.t("admin.campagnes.filtres.tags.depuis", valeur: "01/01/2025")
    expect(depuis.q).to eq("created_at_lteq" => "2025-12-31")
    expect(avant.libelle).to eq I18n.t("admin.campagnes.filtres.tags.avant", valeur: "31/12/2025")
  end

  it "décrit chaque situation par son libellé, avec un filtre qui ne retire qu'elle" do
    livraison = create :situation_livraison
    inventaire = create :situation_inventaire
    q = { "situation_id_in" => [ livraison.id, inventaire.id ] }

    premier, second = filtres(q)
    expect(premier.libelle)
      .to eq I18n.t("admin.campagnes.filtres.tags.situation", valeur: livraison.libelle)
    expect(premier.q).to eq("situation_id_in" => [ inventaire.id ])
    expect(second.libelle)
      .to eq I18n.t("admin.campagnes.filtres.tags.situation", valeur: inventaire.libelle)
  end

  it "ignore une date invalide" do
    expect(filtres({ "created_at_gteq" => "pas une date" })).to be_empty
  end
end

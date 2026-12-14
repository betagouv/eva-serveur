require "rails_helper"

describe Comptes::FiltresActifs do
  def libelles(q)
    described_class.new(q, structures: Structure.all).filtres.map(&:libelle)
  end

  it "n'a aucun filtre sans paramètre de recherche" do
    expect(libelles(nil)).to be_empty
  end

  it "décrit la recherche" do
    expect(libelles({ "nom_prenom_ou_email_contient" => "paul" }))
      .to eq [ I18n.t("admin.comptes.filtres.tags.recherche", valeur: "paul") ]
  end

  it "décrit l'accès par sa traduction" do
    expect(libelles({ "statut_validation_in" => [ "acceptee" ] })).to eq [
      I18n.t("admin.comptes.filtres.tags.acces",
             valeur: I18n.t("activerecord.attributes.compte.statuts_validation.acceptee"))
    ]
  end

  it "décrit la structure par son nom" do
    structure = create :structure_locale, nom: "Ma structure"

    expect(libelles({ "structure_id_eq" => structure.id.to_s }))
      .to eq [ I18n.t("admin.comptes.filtres.tags.structure", valeur: "Ma structure") ]
  end

  it "décrit le rôle par sa traduction" do
    expect(libelles({ "role_in" => [ "conseiller" ] })).to eq [
      I18n.t("admin.comptes.filtres.tags.role",
             valeur: I18n.t("activerecord.attributes.compte.roles.conseiller"))
    ]
  end

  it "décrit le type de structure par sa traduction" do
    expect(libelles({ "structure_type_structure_eq" => "mission_locale" })).to eq [
      I18n.t("admin.comptes.filtres.tags.type_structure",
             valeur: I18n.t("activerecord.attributes.structure.type_structure.mission_locale"))
    ]
  end

  it "décrit la région" do
    expect(libelles({ "structure_region_in" => [ "Bretagne" ] }))
      .to eq [ I18n.t("admin.comptes.filtres.tags.region", valeur: "Bretagne") ]
  end

  it "décrit la période de création" do
    date = I18n.l(Date.new(2026, 1, 15), format: :short)

    expect(libelles({ "created_at_gteq" => "2026-01-15" }))
      .to eq [ I18n.t("admin.comptes.filtres.tags.depuis", valeur: date) ]
  end

  describe "statistique choisie" do
    it "la décrit par un tag qui retire la statistique" do
      filtre = described_class.new({}, structures: Structure.all, statistique: "actives")
                              .filtres.sole

      expect(filtre.libelle).to eq I18n.t(
        "admin.comptes.filtres.tags.statistiques",
        valeur: I18n.t("admin.comptes.filtres.statistiques.actives")
      )
      expect(filtre.parametres_retires).to eq [ "scope" ]
    end

    it "n'ajoute pas de tag pour Tout" do
      expect(described_class.new({}, structures: Structure.all, statistique: "all").filtres)
        .to be_empty
    end
  end
end

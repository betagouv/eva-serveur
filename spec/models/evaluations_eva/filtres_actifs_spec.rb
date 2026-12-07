require "rails_helper"

describe EvaluationsEva::FiltresActifs do
  let(:campagne) { create :campagne, libelle: "Parcours complet" }
  let(:responsable) { create :compte, prenom: "Andrée", nom: "Admin" }

  def libelles(q)
    described_class.new(q, campagnes: Campagne.all, structures: Structure.all,
                           responsables: Compte.all).filtres.map(&:libelle)
  end

  def tag(type, valeur)
    I18n.t("admin.evaluations_eva.filtres.tags.#{type}", valeur: valeur)
  end

  it "décrit chaque filtre de la barre dans l'ordre de la barre" do
    q = { "beneficiaire_nom_ou_code_contient" => "Laure",
          "campagne_id_eq" => campagne.id.to_s,
          "created_at_gteq" => "2025-01-01",
          "created_at_lteq" => "2025-02-01",
          "responsable_suivi_id_eq" => responsable.id.to_s,
          "statut_suivi_in" => [ "reporte" ] }

    expect(libelles(q)).to eq [
      tag(:recherche, "Laure"), tag(:campagne, "Parcours complet"),
      tag(:depuis, "01/01/2025"), tag(:avant, "01/02/2025"),
      tag(:responsable, responsable.display_name),
      tag(:suivi, I18n.t("statut_suivi.reporte"))
    ]
  end

  it "ignore un responsable hors des comptes accessibles" do
    filtres = described_class.new({ "responsable_suivi_id_eq" => responsable.id.to_s },
                                  campagnes: Campagne.none, structures: Structure.none,
                                  responsables: Compte.none).filtres
    expect(filtres).to be_empty
  end
end

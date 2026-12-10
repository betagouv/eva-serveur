require "rails_helper"

describe RenommeBeneficiairesAnonymisesJob, type: :job do
  context "quand le bénéficiaire a été anonymisé avec un nom généré" do
    let!(:beneficiaire) { create :beneficiaire, nom: "Nom Généré", anonymise_le: 1.year.ago }

    it "s'appelle désormais Bénéficiaire anonyme" do
      described_class.perform_now

      expect(beneficiaire.reload.nom).to eq Beneficiaire::NOM_ANONYME
    end
  end

  context "quand le bénéficiaire anonymisé a été supprimé" do
    let!(:beneficiaire) do
      create :beneficiaire, nom: "Nom Généré", anonymise_le: 1.year.ago, deleted_at: 1.day.ago
    end

    it "s'appelle aussi Bénéficiaire anonyme" do
      described_class.perform_now

      expect(Beneficiaire.with_deleted.find(beneficiaire.id).nom).to eq Beneficiaire::NOM_ANONYME
    end
  end

  context "quand le bénéficiaire n'est pas anonymisé" do
    let!(:beneficiaire) { create :beneficiaire, nom: "Vrai Nom" }

    it "garde son nom" do
      described_class.perform_now

      expect(beneficiaire.reload.nom).to eq "Vrai Nom"
    end
  end
end

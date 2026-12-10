require 'rails_helper'

describe AnonymisationBeneficiairesJob, type: :job do
  it "n'anonymise pas les bénéficiaires qui ont au moins une évaluations recente" do
    date_anonymisation = Time.zone.local(2025, 1, 2, 12, 0, 0)
    Timecop.freeze(date_anonymisation) do
      beneficiaire = create :beneficiaire, nom: 'nom'
      ancienne_evaluation = create :evaluation, created_at: Time.zone.local(2020, 1, 1),
                                                beneficiaire: beneficiaire
      evaluation_recente = create :evaluation, created_at: Time.zone.local(2020, 1, 3),
                                               beneficiaire: beneficiaire

      described_class.perform_now

      expect(beneficiaire.reload.anonymise_le).to be_nil
    end
  end

  it "anonymise les bénéficiaires qui n'ont que des évaluations ancienne" do
    date_anonymisation = Time.zone.local(2025, 1, 2, 12, 0, 0)
    Timecop.freeze(date_anonymisation) do
      beneficiaire = create :beneficiaire, nom: 'nom'
      ancienne_evaluation = create :evaluation, created_at: Time.zone.local(2020, 1, 1),
                                                beneficiaire: beneficiaire
      autre_evaluation_ancienne = create :evaluation, created_at: Time.zone.local(2019, 1, 1),
                                                      beneficiaire: beneficiaire

      described_class.perform_now

      beneficiaire.reload

      expect(beneficiaire.anonymise_le).to eq date_anonymisation
      expect(beneficiaire.nom).to eq Beneficiaire::NOM_ANONYME
    end
  end

  it "anonymise les bénéficiaires même supprimés" do
    date_anonymisation = Time.zone.local(2025, 1, 2, 12, 0, 0)
    Timecop.freeze(date_anonymisation) do
      beneficiaire = create :beneficiaire, nom: 'nom'
      create :evaluation, created_at: Time.zone.local(2020, 1, 1), beneficiaire: beneficiaire
      beneficiaire.destroy

      described_class.perform_now

      beneficiaire = Beneficiaire.with_deleted.find(beneficiaire.id)

      expect(beneficiaire.anonymise_le).to eq date_anonymisation
      expect(beneficiaire.nom).to eq Beneficiaire::NOM_ANONYME
    end
  end

  it "anonymise les bénéficiaires dont les évaluations anciennes sont supprimées" do
    date_anonymisation = Time.zone.local(2025, 1, 2, 12, 0, 0)
    Timecop.freeze(date_anonymisation) do
      beneficiaire = create :beneficiaire, nom: 'nom'
      evaluation = create :evaluation, created_at: Time.zone.local(2020, 1, 1),
                                       beneficiaire: beneficiaire
      evaluation.destroy

      described_class.perform_now

      beneficiaire.reload

      expect(beneficiaire.anonymise_le).to eq date_anonymisation
      expect(beneficiaire.nom).to eq Beneficiaire::NOM_ANONYME
    end
  end

  it "n'anonymise pas les bénéficiaires déjà annonymisé" do
    date_anonymisation = Time.zone.local(2025, 1, 2, 12, 0, 0)
    Timecop.freeze(date_anonymisation) do
      annonymisation_existante = Time.zone.local(2024, 1, 1, 0, 0, 0)
      beneficiaire = create :beneficiaire, nom: 'nom', anonymise_le: annonymisation_existante

      described_class.perform_now

      expect(beneficiaire.reload.anonymise_le).to eq annonymisation_existante
    end
  end
end

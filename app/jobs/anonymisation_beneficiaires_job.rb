class AnonymisationBeneficiairesJob < ApplicationJob
  queue_as :default

  ANNEES_CONSERVEES = 5

  def perform
    beneficiaires_a_annonymiser.find_each do |beneficiaire|
      Anonymisation::Beneficiaire.new(beneficiaire).anonymise
    end
  end

  private

  def beneficiaires_a_annonymiser
    Beneficiaire
      .with_deleted
      .select("beneficiaires.*")
      .where(anonymise_le: nil)
      .joins("INNER JOIN evaluations ON evaluations.beneficiaire_id = beneficiaires.id")
      .group("beneficiaires.id").having(
        "MAX(evaluations.created_at) < ?", ANNEES_CONSERVEES.years.ago
      )
  end
end

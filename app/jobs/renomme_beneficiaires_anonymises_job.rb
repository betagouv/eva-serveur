# Renomme les bénéficiaires anonymisés avant EVA-1245, qui portaient un faux nom généré.
# Par lots de 1 000 (défaut de Rails) pour garder des verrous courts sur la table.
class RenommeBeneficiairesAnonymisesJob < ApplicationJob
  queue_as :default

  def perform
    Beneficiaire.with_deleted
                .where.not(anonymise_le: nil)
                .in_batches
                .update_all(nom: Beneficiaire::NOM_ANONYME, updated_at: Time.current)
  end
end

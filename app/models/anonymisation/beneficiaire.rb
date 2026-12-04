module Anonymisation
  class Beneficiaire < Anonymisation::Base
    def anonymise
      super do |beneficiaire|
        beneficiaire.nom = ::Beneficiaire::NOM_ANONYME
      end
    end
  end
end

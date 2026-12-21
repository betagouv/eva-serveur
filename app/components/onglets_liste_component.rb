class OngletsListeComponent < ViewComponent::Base
  renders_many :onglets, "OngletsListe::OngletComponent"

  def initialize(libelle:)
    @libelle = libelle
  end
end

module FiltresListe
  class FiltreRapideComponent < ViewComponent::Base
    attr_reader :id_case

    def initialize(formulaire:, id:, nom:, valeur:, libelle:, coche: false, pastille: nil)
      @formulaire = formulaire
      @id_case = id
      @nom = nom
      @valeur = valeur
      @libelle = libelle
      @coche = coche
      @pastille = pastille
    end
  end
end

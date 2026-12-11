module FiltresListe
  class FiltreRapideComponent < ViewComponent::Base
    def initialize(formulaire:, nom:, valeur:, libelle:, coche: false, pastille: nil)
      @formulaire = formulaire
      @nom = nom
      @valeur = valeur
      @libelle = libelle
      @coche = coche
      @pastille = pastille
    end

    def id_case
      "filtre-#{@valeur.to_s.dasherize}"
    end
  end
end

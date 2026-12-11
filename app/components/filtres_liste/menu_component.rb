module FiltresListe
  class MenuComponent < ViewComponent::Base
    def initialize(libelle:, menu:)
      @libelle = libelle
      @menu = menu
    end
  end
end

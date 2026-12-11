module FiltresListe
  class FiltreCasesComponent < ViewComponent::Base
    def initialize(q:, libelle:, menu:, champ:, options:)
      @libelle = libelle
      @menu = menu
      @champ = champ
      @options = options
      @choisies = Array(q[champ]).map(&:to_s)
    end

    def id_case(valeur)
      "#{@menu}-#{valeur.to_s.parameterize}"
    end

    def choisie?(valeur)
      @choisies.include?(valeur.to_s)
    end

    def derniere?(index)
      index == @options.size - 1
    end
  end
end

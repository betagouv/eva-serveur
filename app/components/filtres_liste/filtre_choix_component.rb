module FiltresListe
  class FiltreChoixComponent < ViewComponent::Base
    def initialize(type:, libelle:, menu:, nom:, options:, choisies:)
      @type = type
      @libelle = libelle
      @menu = menu
      @nom = nom
      @options = options
      @choisies = Array(choisies).map(&:to_s)
    end

    def champ(valeur, index)
      if @type == :case_a_cocher
        check_box_tag @nom, valeur, choisie?(valeur), id: id_choix(index)
      else
        radio_button_tag @nom, valeur, choisie?(valeur), id: id_choix(index)
      end
    end

    def classe_groupe
      @type == :case_a_cocher ? "fr-checkbox-group" : "fr-radio-group"
    end

    def id_choix(index)
      "#{@menu}-#{index}"
    end

    def choisie?(valeur)
      @choisies.include?(valeur.to_s)
    end

    def derniere?(index)
      index == @options.size - 1
    end
  end
end

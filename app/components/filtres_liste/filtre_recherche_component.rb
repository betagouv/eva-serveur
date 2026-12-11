module FiltresListe
  class FiltreRechercheComponent < ViewComponent::Base
    def initialize(q:, libelle:, menu:, champ:, affichage:, libelle_champ:,
                   url: nil, recherche_dans: nil, ordre: nil, selection: nil, options: nil)
      @libelle = libelle
      @menu = menu
      @champ = champ
      @affichage = affichage
      @libelle_champ = libelle_champ
      @url = url
      @recherche_dans = recherche_dans
      @ordre = ordre
      @options = options
      @selection = options ? option_choisie(q[champ]) : enregistrement_choisi(selection)
    end

    private

    def option_choisie(id)
      return if id.blank?

      option = @options.find { it[:id].to_s == id.to_s }
      option && { id: option[:id], libelle: option[@affichage.to_sym] }
    end

    def enregistrement_choisi(enregistrement)
      enregistrement && { id: enregistrement.id, libelle: enregistrement.public_send(@affichage) }
    end
  end
end

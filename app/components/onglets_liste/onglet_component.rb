module OngletsListe
  class OngletComponent < ViewComponent::Base
    def initialize(libelle:, nombre:, libelle_nombre:, url:, actif: false, pastille: nil, data: {})
      @libelle = libelle
      @nombre = nombre
      @libelle_nombre = libelle_nombre
      @url = url
      @actif = actif
      @pastille = pastille
      @data = data
    end

    def call
      link_to @url, class: classes, aria: { current: (@actif ? "page" : nil) },
                    data: @data do
        safe_join([ pastille, @libelle, nombre ].compact)
      end
    end

    private

    def classes
      [ "onglets-liste__onglet", ("onglets-liste__onglet--actif" if @actif) ].compact.join(" ")
    end

    def pastille
      render(PastilleComponent.new(couleur: @pastille)) if @pastille
    end

    def nombre
      safe_join([
        tag.span(@nombre, class: "fr-tag fr-tag--sm onglets-liste__nombre", aria: { hidden: true }),
        tag.span("(#{@libelle_nombre})", class: "fr-sr-only")
      ])
    end
  end
end

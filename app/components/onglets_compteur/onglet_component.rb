module OngletsCompteur
  class OngletComponent < ViewComponent::Base
    attr_reader :id, :courant

    def initialize(id:, panneau:, libelle:, url:, nombre:, description_nombre:, courant: false,
                   pastille: nil)
      @id = id
      @panneau = panneau
      @libelle = libelle
      @url = url
      @nombre = nombre
      @description_nombre = description_nombre
      @courant = courant
      @pastille = pastille
    end

    def call
      link_to @url, id: @id, class: classes, role: "tab", tabindex: courant ? 0 : -1,
                    aria: { selected: courant, controls: @panneau },
                    data: { filtres_liste_lien: true } do
        safe_join([ pastille, @libelle, compteur ].compact)
      end
    end

    private

    def classes
      [ "onglets-compteur__onglet", ("onglets-compteur__onglet--courant" if courant) ]
    end

    def pastille
      return if @pastille.nil?

      tag.span(render(PastilleComponent.new(couleur: @pastille)),
               class: "onglets-compteur__pastille", aria: { hidden: true })
    end

    def compteur
      safe_join([ tag.span(@nombre, class: "fr-tag fr-tag--sm", aria: { hidden: true }),
                  tag.span(@description_nombre, class: "fr-sr-only") ])
    end
  end
end

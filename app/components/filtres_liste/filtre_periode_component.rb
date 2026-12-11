module FiltresListe
  class FiltrePeriodeComponent < ViewComponent::Base
    MENU = "filtre-periode".freeze

    def initialize(q:, libelle:, libelle_depuis:, libelle_avant:)
      @q = q
      @libelle = libelle
      @bornes = { created_at_gteq: libelle_depuis, created_at_lteq: libelle_avant }
    end
  end
end

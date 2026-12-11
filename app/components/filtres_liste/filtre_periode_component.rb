module FiltresListe
  class FiltrePeriodeComponent < ViewComponent::Base
    MENU = "filtre-periode".freeze

    def initialize(q:, libelle:, libelle_depuis:, libelle_avant:, attribut_date: :created_at)
      @q = q
      @libelle = libelle
      @libelles_par_champ = { "#{attribut_date}_gteq" => libelle_depuis,
                              "#{attribut_date}_lteq" => libelle_avant }
    end
  end
end

module EvaluationsEva
  class Onglets
    SCOPE_PAR_DEFAUT = "all".freeze
    DEFINITIONS = {
      SCOPE_PAR_DEFAUT => { cle: "tous" },
      "illettrisme_potentiel" => { cle: "en_difficulte", pastille: "alerte" }
    }.freeze

    def initialize(scope_courant:, nombres:, url:)
      @scope_courant = scope_courant
      @nombres = nombres
      @url = url
    end

    def onglets
      DEFINITIONS.map do |scope, definition|
        nombre = @nombres.fetch(scope)
        {
          libelle: I18n.t("admin.evaluations_eva.onglets.#{definition[:cle]}"),
          nombre: nombre,
          libelle_nombre: I18n.t("admin.evaluations_eva.onglets.nombre_evaluations", count: nombre),
          url: @url.call(scope_dans_url(scope)),
          actif: scope == @scope_courant,
          pastille: definition[:pastille]
        }
      end
    end

    private

    def scope_dans_url(scope)
      scope unless scope == SCOPE_PAR_DEFAUT
    end
  end
end

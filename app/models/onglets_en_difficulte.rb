class OngletsEnDifficulte
  SCOPE_PAR_DEFAUT = "all".freeze

  def initialize(scope_en_difficulte:, traductions:, cle_nombre:, scope_courant:, nombre:,
                 url:)
    @scope_en_difficulte = scope_en_difficulte
    @traductions = traductions
    @cle_nombre = cle_nombre
    @scope_courant = scope_courant
    @nombre = nombre
    @url = url
  end

  def onglets
    [
      onglet(SCOPE_PAR_DEFAUT, :tous),
      onglet(@scope_en_difficulte, :en_difficulte, pastille: "alerte")
    ]
  end

  private

  def onglet(scope, libelle, pastille: nil)
    nombre = @nombre.call(scope)
    {
      libelle: I18n.t(libelle, scope: @traductions),
      nombre: nombre,
      libelle_nombre: I18n.t(@cle_nombre, scope: @traductions, count: nombre),
      url: @url.call(scope_dans_url(scope)),
      actif: scope == @scope_courant,
      pastille: pastille
    }
  end

  def scope_dans_url(scope)
    scope unless scope == SCOPE_PAR_DEFAUT
  end
end

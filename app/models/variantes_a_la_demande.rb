class VariantesALaDemande
  DUREE_DEMANDE_GENERATION = 10.minutes

  def ou_original(variante)
    return variante if variante.key

    demande_generation(variante)
    variante.blob
  end

  private

  def demande_generation(variante)
    premiere_demande = Rails.cache.write([ "variante_demandee", variante.blob.id,
                                           variante.variation.digest ], true,
                                         unless_exist: true,
                                         expires_in: DUREE_DEMANDE_GENERATION)
    return unless premiere_demande

    RedimensionneIllustrationJob.perform_later(variante.blob, variante.variation.key)
  end
end

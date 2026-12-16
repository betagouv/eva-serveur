class VariantesStockees
  PREFIXE = "variants/".freeze
  DUREE_CACHE_LISTE = 1.minute
  DUREE_DEMANDE_GENERATION = 10.minutes

  def initialize(service = ActiveStorage::Blob.service)
    @service = service
  end

  def ou_original(variante)
    return variante if stockee?(variante.key)

    demande_generation(variante)
    variante.blob
  end

  def stockee?(cle)
    return @service.exist?(cle) unless @service.respond_to?(:bucket)

    cles_du_bucket.include?(cle)
  end

  private

  # Une seule requête de listage S3 par tranche de 1 000 objets, au lieu d'une requête HEAD
  # par variante
  def cles_du_bucket
    Rails.cache.fetch("variantes_stockees", expires_in: DUREE_CACHE_LISTE,
                                            race_condition_ttl: 10.seconds) do
      @service.bucket.objects(prefix: PREFIXE).map(&:key).to_set
    end
  end

  def demande_generation(variante)
    premiere_demande = Rails.cache.write([ "variante_demandee", variante.key ], true,
                                         unless_exist: true,
                                         expires_in: DUREE_DEMANDE_GENERATION)
    return unless premiere_demande

    RedimensionneIllustrationJob.perform_later(variante.blob, variante.variation.key)
  end
end

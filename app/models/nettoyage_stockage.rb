class NettoyageStockage
  # Un fichier est envoyé avant l'enregistrement de son blob (create_and_upload!).
  MARGE_TELEVERSEMENT = 1.hour
  # Seule forme de clé produite par Active Storage : tout autre objet a pu être
  # déposé hors de l'application, il n'est jamais supprimé.
  FORMAT_CLE_ACTIVE_STORAGE = /\A[a-z0-9]{28}\z/
  PREFIXE_ANCIENNES_VARIANTES = "variants/".freeze
  CATEGORIES_A_SUPPRIMER = %i[orphelin ancien_format_variantes].freeze
  TAILLE_LOT_SUPPRESSION = 1000

  def initialize(bucket = ActiveStorage::Blob.service.bucket)
    @bucket = bucket
  end

  def inventaire
    objets_par_categorie.transform_values do |objets|
      { nombre: objets.size, octets: objets.sum(&:size) }
    end
  end

  def supprime_orphelins
    cles = objets_par_categorie.values_at(*CATEGORIES_A_SUPPRIMER).compact.flatten.map(&:key)
    cles.each_slice(TAILLE_LOT_SUPPRESSION) do |lot|
      @bucket.delete_objects(delete: { objects: lot.map { |cle| { key: cle } } })
    end
    cles.size
  end

  private

  def objets_par_categorie
    @objets_par_categorie ||= begin
      cles_referencees = ActiveStorage::Blob.pluck(:key).to_set
      limite = MARGE_TELEVERSEMENT.ago
      @bucket.objects.group_by { |objet| categorie(objet, cles_referencees, limite) }
    end
  end

  def categorie(objet, cles_referencees, limite)
    if cles_referencees.include?(objet.key) then :reference
    elsif objet.last_modified > limite then :recent
    elsif objet.key.start_with?(PREFIXE_ANCIENNES_VARIANTES) then :ancien_format_variantes
    elsif objet.key.match?(FORMAT_CLE_ACTIVE_STORAGE) then :orphelin
    else :format_inattendu
    end
  end
end

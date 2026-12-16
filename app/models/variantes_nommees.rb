class VariantesNommees
  def pour_chaque_variante
    ActiveStorage::Attachment.joins(:blob).includes(:blob)
                             .where("active_storage_blobs.content_type LIKE 'image/%'")
                             .find_each do |piece_jointe|
      next unless piece_jointe.blob.variable?

      noms(piece_jointe).each { |nom_variante| yield piece_jointe, nom_variante }
    end
  end

  def manquantes
    variantes_stockees = VariantesStockees.new
    resultat = []
    pour_chaque_variante do |piece_jointe, nom_variante|
      next if variantes_stockees.stockee?(piece_jointe.variant(nom_variante).key)

      resultat << "#{piece_jointe.record_type}##{piece_jointe.record_id} " \
                  "#{piece_jointe.name}/#{nom_variante}"
    end
    resultat
  end

  private

  def noms(piece_jointe)
    piece_jointe.record_type.constantize
                .reflect_on_attachment(piece_jointe.name)&.named_variants&.keys.to_a
  end
end

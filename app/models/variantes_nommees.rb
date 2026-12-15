class VariantesNommees
  def chaque
    ActiveStorage::Attachment.joins(:blob).includes(:blob)
                             .where("active_storage_blobs.content_type LIKE 'image/%'")
                             .find_each do |piece_jointe|
      next unless piece_jointe.blob.variable?

      noms(piece_jointe).each { |nom| yield piece_jointe, nom }
    end
  end

  def manquantes
    resultat = []
    chaque do |piece_jointe, nom|
      next if piece_jointe.blob.service.exist?(piece_jointe.variant(nom).key)

      resultat << "#{piece_jointe.record_type}##{piece_jointe.record_id} " \
                  "#{piece_jointe.name}/#{nom}"
    end
    resultat
  end

  private

  def noms(piece_jointe)
    piece_jointe.record_type.constantize
                .reflect_on_attachment(piece_jointe.name)&.named_variants&.keys.to_a
  end
end

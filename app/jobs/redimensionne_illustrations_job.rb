class RedimensionneIllustrationsJob < ApplicationJob
  queue_as :default

  def perform
    VariantesNommees.new.pour_chaque_variante do |piece_jointe, nom_variante|
      RedimensionneIllustrationJob.perform_later(piece_jointe.record, piece_jointe.name,
                                                 nom_variante.to_s)
    end
  end
end

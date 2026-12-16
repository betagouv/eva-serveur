class RedimensionneIllustrationsJob < ApplicationJob
  queue_as :default

  def perform
    VariantesNommees.new.pour_chaque_variante do |piece_jointe, nom_variante|
      RedimensionneIllustrationJob.perform_later(piece_jointe.blob,
                                                 piece_jointe.variant(nom_variante).variation.key)
    end
  end
end

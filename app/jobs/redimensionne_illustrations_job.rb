class RedimensionneIllustrationsJob < ApplicationJob
  queue_as :default

  def perform
    VariantesNommees.new.chaque do |piece_jointe, nom|
      RedimensionneIllustrationJob.perform_later(piece_jointe.record, piece_jointe.name, nom.to_s)
    end
  end
end

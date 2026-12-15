class RedimensionneIllustrationJob < ApplicationJob
  include Sidekiq::Throttled::Job

  queue_as :default

  sidekiq_throttle concurrency: { limit: 1 }

  def perform(enregistrement, piece_jointe, variante)
    enregistrement.public_send(piece_jointe).variant(variante.to_sym).processed
  end
end

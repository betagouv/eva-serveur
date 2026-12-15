class RedimensionneIllustrationJob < ApplicationJob
  include Sidekiq::Throttled::Job

  queue_as :default

  sidekiq_throttle concurrency: { limit: 1 }

  # Valeurs par défaut : jobs déjà en file, mis en attente avec la seule question
  def perform(enregistrement, piece_jointe = "illustration", variante = "defaut")
    enregistrement.public_send(piece_jointe).variant(variante.to_sym).processed
  end
end

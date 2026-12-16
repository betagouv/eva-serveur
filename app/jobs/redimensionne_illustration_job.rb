class RedimensionneIllustrationJob < ApplicationJob
  include Sidekiq::Throttled::Job

  queue_as :default

  discard_on ActiveJob::DeserializationError

  sidekiq_throttle concurrency: { limit: 1 }

  def perform(blob, cle_variation)
    blob.variant(cle_variation).processed
  end
end

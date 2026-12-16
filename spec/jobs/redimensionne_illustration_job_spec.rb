require 'rails_helper'

describe RedimensionneIllustrationJob, type: :job do
  let(:image) { Rack::Test::UploadedFile.new(Rails.root.join('spec/support/programme_tele.png')) }

  it "abandonne le job quand l'image a été supprimée avant son exécution" do
    opco = create(:opco, logo: image)
    blob = opco.logo.blob
    described_class.perform_later(blob, opco.logo.variant(:defaut).variation.key)
    opco.logo.purge

    expect { perform_enqueued_jobs }.not_to raise_error
  end
end

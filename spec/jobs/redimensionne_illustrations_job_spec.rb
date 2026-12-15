require 'rails_helper'

describe RedimensionneIllustrationsJob, type: :job do
  let(:image) { Rack::Test::UploadedFile.new(Rails.root.join('spec/support/programme_tele.png')) }

  it 'génère les variantes manquantes des questions et des OPCO' do
    create(:question_sous_consigne, illustration: image)
    create(:opco, logo: image)

    perform_enqueued_jobs { described_class.perform_now }

    expect(VariantesNommees.new.manquantes).to be_empty
  end
end

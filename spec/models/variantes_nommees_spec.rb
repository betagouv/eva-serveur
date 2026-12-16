require 'rails_helper'

describe VariantesNommees do
  let(:image) { Rack::Test::UploadedFile.new(Rails.root.join('spec/support/programme_tele.png')) }
  let!(:question) { create(:question_sous_consigne, illustration: image) }
  let!(:opco) { create(:opco, logo: image) }

  describe '#manquantes' do
    it 'liste les variantes nommées absentes du stockage' do
      expect(described_class.new.manquantes).to contain_exactly(
        "Question##{question.id} illustration/defaut",
        "Opco##{opco.id} logo/defaut"
      )
    end

    it 'ignore les variantes déjà générées' do
      question.illustration.variant(:defaut).processed
      opco.logo.variant(:defaut).processed

      expect(described_class.new.manquantes).to be_empty
    end

    it 'retrouve les variantes déjà générées après un changement de SECRET_KEY_BASE' do
      question.illustration.variant(:defaut).processed
      opco.logo.variant(:defaut).processed

      allow(ActiveStorage).to receive(:verifier)
        .and_return(ActiveSupport::MessageVerifier.new('nouveau secret'))

      expect(described_class.new.manquantes).to be_empty
    end
  end
end

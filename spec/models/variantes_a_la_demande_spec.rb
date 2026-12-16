require 'rails_helper'

describe VariantesALaDemande do
  let(:image) { Rack::Test::UploadedFile.new(Rails.root.join('spec/support/programme_tele.png')) }
  let(:question) { create(:question_sous_consigne, illustration: image) }
  let(:variante) { question.illustration.variant(:defaut) }

  describe '#ou_original' do
    it 'retourne la variante quand elle est générée' do
      variante.processed

      expect(described_class.new.ou_original(question.illustration.variant(:defaut)).key)
        .to eq variante.key
    end

    it "retourne l'original et génère la variante quand elle manque" do
      expect(described_class.new.ou_original(variante)).to eq question.illustration.blob

      perform_enqueued_jobs

      expect(question.illustration.variant(:defaut).key).to be_present
    end

    it 'ne demande la génération qu’une fois tant que la variante manque' do
      allow(Rails).to receive(:cache).and_return(ActiveSupport::Cache::MemoryStore.new)

      expect do
        2.times { described_class.new.ou_original(variante) }
      end.to have_enqueued_job(RedimensionneIllustrationJob).exactly(:once)
    end
  end
end

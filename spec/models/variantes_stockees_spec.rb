require 'rails_helper'

describe VariantesStockees do
  let(:image) { Rack::Test::UploadedFile.new(Rails.root.join('spec/support/programme_tele.png')) }
  let(:question) { create(:question_sous_consigne, illustration: image) }
  let(:variante) { question.illustration.variant(:defaut) }

  describe '#stockee?' do
    context 'avec un stockage S3' do
      let(:bucket) { double }
      let(:service) { double(bucket: bucket) }

      before do
        allow(bucket).to receive(:objects).with(prefix: 'variants/')
                                          .and_return([ double(key: 'variants/abc/123') ])
      end

      it 'cherche la clé dans la liste des variantes du bucket' do
        expect(described_class.new(service).stockee?('variants/abc/123')).to be true
        expect(described_class.new(service).stockee?('variants/abc/456')).to be false
      end
    end

    context 'avec un autre stockage' do
      it 'vérifie la présence du fichier' do
        expect(described_class.new.stockee?(variante.key)).to be false

        variante.processed

        expect(described_class.new.stockee?(variante.key)).to be true
      end
    end
  end

  describe '#ou_original' do
    it 'retourne la variante quand elle est stockée' do
      variante.processed

      expect(described_class.new.ou_original(variante)).to eq variante
    end

    it "retourne l'original et génère la variante quand elle manque" do
      expect(described_class.new.ou_original(variante)).to eq question.illustration.blob

      perform_enqueued_jobs

      expect(described_class.new.stockee?(variante.key)).to be true
    end

    it 'ne demande la génération qu’une fois tant que la variante manque' do
      allow(Rails).to receive(:cache).and_return(ActiveSupport::Cache::MemoryStore.new)

      expect do
        2.times { described_class.new.ou_original(variante) }
      end.to have_enqueued_job(RedimensionneIllustrationJob).exactly(:once)
    end
  end
end

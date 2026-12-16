require 'rails_helper'

describe 'stockage:supprime_orphelins' do
  include_context 'rake'

  let(:nettoyage) do
    instance_double(NettoyageStockage,
                    inventaire: { reference: { nombre: 2, octets: 3_145_728 },
                                  orphelin: { nombre: 5, octets: 1_048_576 } },
                    supprime_orphelins: 5)
  end
  let(:logger) { RakeLogger.logger }

  before do
    allow(NettoyageStockage).to receive(:new).and_return(nettoyage)
    allow(logger).to receive(:info)
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with('SUPPRIME').and_return(supprime)
  end

  context 'sans SUPPRIME=1' do
    let(:supprime) { nil }

    it "affiche l'inventaire sans rien supprimer" do
      subject.invoke
      expect(logger).to have_received(:info).with('reference : 2 objets, 3.0 Mo')
      expect(logger).to have_received(:info).with('orphelin : 5 objets, 1.0 Mo')
      expect(nettoyage).not_to have_received(:supprime_orphelins)
    end
  end

  context 'avec SUPPRIME=1' do
    let(:supprime) { '1' }

    it 'supprime les orphelins et en affiche le nombre' do
      subject.invoke
      expect(nettoyage).to have_received(:supprime_orphelins)
      expect(logger).to have_received(:info).with('5 objets supprimés')
    end
  end
end

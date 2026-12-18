require 'rails_helper'

describe NettoyageStockage do
  subject(:nettoyage) { described_class.new(bucket) }

  let(:bucket) { double(objects: objets) }
  let(:lots_supprimes) { [] }
  let(:blob) { ActiveStorage::Blob.create_and_upload!(io: StringIO.new('image'), filename: 'image.png') }
  let(:il_y_a_deux_heures) { 2.hours.ago }
  let(:objets) do
    [
      objet(blob.key, 10),
      objet('orphelin0000000000000000000a', 20),
      objet('orphelin0000000000000000000b', 30),
      objet("variants/#{blob.key}/abcdef", 40),
      objet('recent00000000000000000000aa', 50, 10.minutes.ago),
      objet('exports/statistiques.csv', 60)
    ]
  end

  before do
    allow(bucket).to receive(:delete_objects) do |parametres|
      lots_supprimes << parametres[:delete][:objects].pluck(:key)
    end
  end

  def objet(cle, taille, modifie_le = il_y_a_deux_heures)
    double(key: cle, size: taille, last_modified: modifie_le)
  end

  describe '#inventaire' do
    it 'classe les objets du bucket et totalise leur taille' do
      expect(nettoyage.inventaire).to eq(
        reference: { nombre: 1, octets: 10 },
        orphelin: { nombre: 2, octets: 50 },
        ancien_format_variantes: { nombre: 1, octets: 40 },
        recent: { nombre: 1, octets: 50 },
        format_inattendu: { nombre: 1, octets: 60 }
      )
      expect(lots_supprimes).to be_empty
    end
  end

  describe '#supprime_orphelins' do
    it "supprime les orphelins et les variantes à l'ancien format, et en renvoie le nombre" do
      expect(nettoyage.supprime_orphelins).to eq 3
      expect(lots_supprimes.flatten).to contain_exactly(
        'orphelin0000000000000000000a',
        'orphelin0000000000000000000b',
        "variants/#{blob.key}/abcdef"
      )
    end

    context 'avec plus de 1000 objets à supprimer' do
      let(:objets) { Array.new(1001) { |index| objet(format('orphelin%020d', index), 1) } }

      it 'les supprime par lots de 1000' do
        nettoyage.supprime_orphelins
        expect(lots_supprimes.map(&:size)).to eq [ 1000, 1 ]
      end
    end
  end
end

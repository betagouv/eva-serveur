require 'rails_helper'
require 'aws-sdk-s3'

describe NettoyageStockage do
  subject(:nettoyage) { described_class.new(bucket) }

  let(:client) { Aws::S3::Client.new(stub_responses: true) }
  let(:bucket) { Aws::S3::Bucket.new('eva-stockage-test', client: client) }
  let(:blob) { ActiveStorage::Blob.create_and_upload!(io: StringIO.new('image'), filename: 'image.png') }
  let(:il_y_a_deux_heures) { 2.hours.ago }
  let(:objets) do
    [
      { key: blob.key, size: 10, last_modified: il_y_a_deux_heures },
      { key: 'orphelin0000000000000000000a', size: 20, last_modified: il_y_a_deux_heures },
      { key: 'orphelin0000000000000000000b', size: 30, last_modified: il_y_a_deux_heures },
      { key: "variants/#{blob.key}/abcdef", size: 40, last_modified: il_y_a_deux_heures },
      { key: 'recent00000000000000000000aa', size: 50, last_modified: 10.minutes.ago },
      { key: 'exports/statistiques.csv', size: 60, last_modified: il_y_a_deux_heures }
    ]
  end

  before { client.stub_responses(:list_objects_v2, contents: objets) }


  describe '#inventaire' do
    it 'classe les objets du bucket et totalise leur taille' do
      expect(nettoyage.inventaire).to eq(
        reference: { nombre: 1, octets: 10 },
        orphelin: { nombre: 2, octets: 50 },
        ancien_format_variantes: { nombre: 1, octets: 40 },
        recent: { nombre: 1, octets: 50 },
        format_inattendu: { nombre: 1, octets: 60 }
      )
    end
  end

  describe '#supprime_orphelins' do
    def cles_supprimees
      client.api_requests
            .select { |requete| requete[:operation_name] == :delete_objects }
            .flat_map { |requete| requete[:params][:delete][:objects].pluck(:key) }
    end

    it "supprime les orphelins et les variantes à l'ancien format, et en renvoie le nombre" do
      expect(nettoyage.supprime_orphelins).to eq 3
      expect(cles_supprimees).to contain_exactly(
        'orphelin0000000000000000000a',
        'orphelin0000000000000000000b',
        "variants/#{blob.key}/abcdef"
      )
    end

    context 'avec plus de 1000 objets à supprimer' do
      let(:objets) do
        Array.new(1001) do |index|
          { key: format('orphelin%020d', index), size: 1, last_modified: il_y_a_deux_heures }
        end
      end

      it 'les supprime par lots de 1000' do
        nettoyage.supprime_orphelins
        lots = client.api_requests.select { |requete| requete[:operation_name] == :delete_objects }
        expect(lots.map { |lot| lot[:params][:delete][:objects].size }).to eq [ 1000, 1 ]
      end
    end
  end
end

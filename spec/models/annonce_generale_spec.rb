require 'rails_helper'

RSpec.describe AnnonceGenerale, type: :model do
  it { is_expected.to validate_presence_of(:texte) }

  describe ".texte_contient" do
    let!(:annonce) { described_class.create!(texte: "Maintenance prévue vendredi") }
    let!(:autre) { described_class.create!(texte: "Nouvelle version disponible") }

    it "trouve une annonce par son texte, sans tenir compte des accents ni de la casse" do
      expect(described_class.texte_contient("PREVUE")).to eq [ annonce ]
    end
  end
end

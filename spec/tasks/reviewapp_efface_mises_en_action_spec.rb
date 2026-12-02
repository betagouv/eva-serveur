require 'rails_helper'

describe 'reviewapp:efface_mises_en_action' do
  include_context 'rake'

  let!(:mise_en_action) { create :mise_en_action }
  let!(:mise_en_action_supprimee) do
    create(:mise_en_action, remplacee_le: Time.zone.now).tap(&:destroy)
  end

  before do
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with('APP').and_return(app)
  end

  context 'en production' do
    let(:app) { 'eva-serveur' }

    it 'refuse d’effacer les mises en action' do
      expect { subject.invoke }.to raise_error(SystemExit)
                               .and output(/eva-serveur-preprod/).to_stderr
      expect(MiseEnAction.with_deleted.count).to eq 2
    end
  end

  context 'sur une review app' do
    let(:app) { 'eva-serveur-preprod-pr1234' }

    it 'refuse d’effacer les mises en action' do
      expect { subject.invoke }.to raise_error(SystemExit)
                               .and output(/eva-serveur-preprod/).to_stderr
      expect(MiseEnAction.with_deleted.count).to eq 2
    end
  end

  context 'en préproduction' do
    let(:app) { 'eva-serveur-preprod' }
    let(:logger) { RakeLogger.logger }

    before { allow(logger).to receive(:info) }

    it 'affiche le nombre de mises en action effacées' do
      subject.invoke
      expect(logger).to have_received(:info).with('2 mises en action effacées')
    end

    it 'efface définitivement toutes les mises en action, y compris celles déjà supprimées' do
      subject.invoke
      expect(MiseEnAction.with_deleted.count).to eq 0
      expect(Evaluation.exists?(mise_en_action.evaluation_id)).to be true
    end
  end
end

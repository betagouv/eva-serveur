require 'rails_helper'
require 'sidekiq/api'

describe 'reviewapp:vide_sidekiq' do
  include_context 'rake'

  let(:file_par_defaut) { instance_double(Sidekiq::Queue, clear: nil) }
  let(:file_pdf) { instance_double(Sidekiq::Queue, clear: nil) }
  let(:relances) { instance_double(Sidekiq::RetrySet, clear: nil) }
  let(:planifies) { instance_double(Sidekiq::ScheduledSet, clear: nil) }

  before do
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with('APP').and_return(app)
    allow(Sidekiq::Queue).to receive(:all).and_return([ file_par_defaut, file_pdf ])
    allow(Sidekiq::RetrySet).to receive(:new).and_return(relances)
    allow(Sidekiq::ScheduledSet).to receive(:new).and_return(planifies)
  end

  context 'en production' do
    let(:app) { 'eva-serveur' }

    it 'refuse de vider les files' do
      expect { subject.invoke }.to raise_error(SystemExit)
                               .and output(/eva-serveur-preprod/).to_stderr
      expect(file_par_defaut).not_to have_received(:clear)
      expect(relances).not_to have_received(:clear)
    end
  end

  context 'sur une review app' do
    let(:app) { 'eva-serveur-preprod-pr1234' }

    it 'refuse de vider les files' do
      expect { subject.invoke }.to raise_error(SystemExit)
                               .and output(/eva-serveur-preprod/).to_stderr
      expect(file_par_defaut).not_to have_received(:clear)
      expect(relances).not_to have_received(:clear)
    end
  end

  context 'en préproduction' do
    let(:app) { 'eva-serveur-preprod' }

    it 'vide les files, les relances et les jobs planifiés' do
      subject.invoke
      expect(file_par_defaut).to have_received(:clear)
      expect(file_pdf).to have_received(:clear)
      expect(relances).to have_received(:clear)
      expect(planifies).to have_received(:clear)
    end
  end
end

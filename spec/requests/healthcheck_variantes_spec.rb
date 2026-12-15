require 'rails_helper'

describe 'Healthcheck des variantes', type: :request do
  let(:image) { Rack::Test::UploadedFile.new(Rails.root.join('spec/support/programme_tele.png')) }
  let!(:opco) { create(:opco, logo: image) }

  it 'échoue quand une variante nommée manque dans le stockage' do
    get '/healthcheck/custom.json'

    expect(response).to have_http_status(503)
  end

  it 'réussit quand toutes les variantes nommées sont générées' do
    opco.logo.variant(:defaut).processed

    get '/healthcheck/custom.json'

    expect(response).to have_http_status(200)
  end
end

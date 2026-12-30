require "rails_helper"

describe "Renvoi des instructions de confirmation", type: :feature do
  let(:textes) { "active_admin.devise.resend_confirmation_instructions" }
  let!(:compte) { create :compte, confirmed_at: nil }

  it "préremplit l'adresse e-mail reçue en paramètre" do
    visit new_compte_confirmation_path(email: compte.email)

    expect(page).to have_field(I18n.t("#{textes}.email_label"), with: compte.email)
  end

  it "envoie les instructions et revient à la connexion" do
    visit new_compte_confirmation_path(email: compte.email)

    expect { click_on I18n.t("#{textes}.submit") }
      .to change { ActionMailer::Base.deliveries.size }.by(1)
    expect(page).to have_current_path(new_compte_session_path)
  end

  it "affiche l'erreur sous le champ et conserve la saisie quand l'adresse est inconnue" do
    visit new_compte_confirmation_path(email: "inconnu@exemple.fr")
    click_on I18n.t("#{textes}.submit")

    expect(page).to have_css("#compte_email-messages .fr-message--error")
    expect(page).to have_field("compte_email", with: "inconnu@exemple.fr")
  end

  it "affiche l'erreur quand le lien de confirmation est invalide" do
    visit compte_confirmation_path(confirmation_token: "invalide")

    expect(page).to have_css(".errors")
    expect(page).to have_css(".carte-v2")
  end

  it "revient au tableau de bord en annulant quand on est connecté" do
    connecte(create(:compte_superadmin))
    visit new_compte_confirmation_path
    click_on I18n.t("#{textes}.annuler")

    expect(page).to have_current_path(admin_dashboard_path)
  end
end

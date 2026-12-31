require "rails_helper"

describe "Titres des pages hors connexion", type: :feature do
  it "titre en h3 la carte du renvoi de confirmation, sous l'introduction en h2" do
    visit new_compte_confirmation_path

    expect(page).to have_css("h2.texte-intro__titre")
    expect(page).to have_css("h3.carte-v2__title")
    expect(page.title).to start_with(
      I18n.t("active_admin.devise.resend_confirmation_instructions.title")
    )
  end

  it "titre en h3 la carte du mot de passe oublié, sous l'introduction en h2" do
    visit new_compte_password_path

    expect(page).to have_css("h2.texte-intro__titre")
    expect(page).to have_css("h3.carte-v2__title")
  end

  it "titre en h2 l'alerte et la carte d'un lien de réinitialisation invalide" do
    visit edit_compte_password_path(reset_password_token: "invalide")

    expect(page).to have_css("h2.fr-alert__title")
    expect(page).to have_css("h2.carte-v2__title")
  end

  it "titre en h2 l'alerte et la carte du changement de mot de passe" do
    jeton, jeton_chiffre = Devise.token_generator.generate(Compte, :reset_password_token)
    create :compte, reset_password_token: jeton_chiffre, reset_password_sent_at: Time.zone.now

    visit edit_compte_password_path(reset_password_token: jeton)

    expect(page).to have_css("h2.fr-alert__title")
    expect(page).to have_css("h2.carte-v2__title")
  end

  it "titre en h2 l'alerte d'une invitation invalide" do
    visit inscription_invitation_invalide_path

    expect(page).to have_css("h2.fr-alert__title")
  end
end

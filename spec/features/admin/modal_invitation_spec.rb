require 'rails_helper'

describe "Admin - Modale d'invitation à une structure", type: :feature do
  let!(:structure) do
    create :structure_locale, :avec_admin, nom: 'Ma structure', type_structure: 'mission_locale'
  end

  before do
    se_connecter_comme_superadmin
    find("body.logged_in")
    visit admin_structure_locale_path(structure)
  end

  it "affiche la modale d'invitation et envoie la demande" do
    expect(page).to have_button("Inviter mes collègues")
    expect(page).to have_selector("*", text: "Inviter quelqu'un", visible: :all)

    fill_in "invitation_email", with: "invite@eva.fr", visible: :all
    fill_in "invitation_message_#{structure.id}", with: "Bienvenue dans l'équipe.",
            visible: :all

    find("button", text: "Envoyer l'invitation", visible: :all).click

    expect(page).to have_content("Invitation envoyée à invite@eva.fr.")
  end

  it "permet de choisir le rôle attribué à l'invité et crée l'invitation avec ce rôle" do
    expect(page).to have_button("Inviter mes collègues")
    click_button "Inviter mes collègues"

    fill_in "invitation_email", with: "admin-invite@eva.fr", visible: :all
    select "Administrateur", from: "invitation_role_#{structure.id}", visible: :all
    find("button", text: "Envoyer l'invitation", visible: :all).click

    expect(page).to have_content("Invitation envoyée à admin-invite@eva.fr.")
    invitation = Invitation.find_by(email_destinataire: "admin-invite@eva.fr")
    expect(invitation).to be_present
    expect(invitation.role).to eq("admin")
  end

  describe "choix du rôle au clavier", :js do
    let(:modale) { find("#fr-modal-invitation-#{structure.id}.fr-modal--opened") }
    let(:champ_role) do
      modale.find("#invitation_role_#{structure.id} + .select2 .select2-selection")
    end
    let(:libelle_admin) { I18n.t("admin.structures.modal_invitation.roles.admin") }

    before do
      click_button I18n.t("admin.structures.modal_invitation.inviter")
      champ_role.send_keys(:enter)
    end

    it "permet de rechercher et choisir le rôle depuis la modale" do
      recherche = modale.find(".select2-search__field")
      recherche.send_keys(libelle_admin[0, 5])
      expect(recherche).to match_selector(":focus")
      recherche.send_keys(:enter)

      expect(modale.find("#invitation_role_#{structure.id}", visible: :all).value)
        .to eq("admin")
    end

    it "rend le focus au champ du rôle une fois le rôle choisi" do
      modale.find(".select2-search__field").send_keys(libelle_admin, :enter)

      expect(champ_role).to match_selector(":focus")
    end

    it "ferme la liste avec Échap sans fermer la modale" do
      modale.find(".select2-search__field").send_keys(:escape)

      expect(modale).to have_no_css(".select2-search__field")
      expect(page).to have_css("#fr-modal-invitation-#{structure.id}.fr-modal--opened")
      expect(champ_role).to match_selector(":focus")
    end

    it "passe au champ suivant avec Tab une fois le rôle choisi" do
      modale.find(".select2-search__field").send_keys(libelle_admin, :enter)
      champ_role.send_keys(:tab)

      expect(modale.find("#invitation_message_#{structure.id}")).to match_selector(":focus")
    end
  end
end

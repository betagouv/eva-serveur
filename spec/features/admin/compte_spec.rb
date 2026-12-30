require 'rails_helper'

describe 'Admin - Compte', type: :feature do
  let!(:ma_structure) { create :structure_locale, nom: 'Ma structure', code_postal: '75012' }
  let!(:compte_superadmin) do
    create :compte_superadmin, structure: ma_structure, email: 'moi@structure'
  end
  let!(:collegue) do
    create :compte_conseiller, structure: ma_structure, email: 'collegue@structure',
                               prenom: 'Collègue'
  end

  before { connecte(compte_connecte) }

  describe 'index' do
    let(:compte_connecte) { compte_superadmin }

    before { visit admin_comptes_path }

    it { expect(page).to have_content 'moi@structure' }

    it "propose le téléchargement XLS sous le tableau" do
      within("#comptes-component") do
        lien = find_link(I18n.t("active_admin.action_items.telechargement_xls.libelle"))
        expect(lien[:href]).to eq admin_comptes_path(format: :xls)
      end
    end

    it "propose la création d'un compte à côté du titre" do
      within("#title_bar") do
        click_link I18n.t("admin.comptes.titre.nouveau")
      end

      expect(page).to have_current_path(new_admin_compte_path)
    end

    it "recherche un compte par son nom, sans tenir compte des accents" do
      fill_in I18n.t("admin.comptes.filtres.rechercher"), with: "collegue"
      click_button I18n.t("admin.comptes.filtres.lancer_recherche")

      expect(page).to have_content "collegue@structure"
      expect(page).not_to have_content "moi@structure"
      expect(page).to have_link I18n.t("admin.comptes.filtres.tags.recherche", valeur: "collegue")
    end

    it "rappelle la saisie quand la recherche ne trouve aucun compte" do
      fill_in I18n.t("admin.comptes.filtres.rechercher"), with: "introuvable"
      click_button I18n.t("admin.comptes.filtres.lancer_recherche")

      expect(page).to have_content I18n.t("admin.filtres_liste.aucun_resultat.recherche",
                                          recherche: "introuvable")
    end

    it "filtre les comptes par accès" do
      create :compte_conseiller, structure: ma_structure, email: "attente@structure",
                                 statut_validation: :en_attente
      visit admin_comptes_path(q: { statut_validation_in: [ "en_attente" ] })

      within("#comptes-component") do
        expect(page).to have_content "attente@structure"
        expect(page).not_to have_content "collegue@structure"
      end
    end
  end

  context 'en tant que superadmin' do
    let(:compte_connecte) do
      create :compte_superadmin, structure: ma_structure
    end

    describe 'Je vois mes informations' do
      it do
        visit admin_compte_path(compte_connecte)

        expect(page).to have_content 'Bonjour Prénom !'
        expect(page).to have_content 'Ici vous pouvez gérer votre compte et ' \
                                     'vos informations personnelles.'
      end

      it "n'affiche pas le titre ActiveAdmin en plus de « Bonjour »" do
        visit admin_compte_path(compte_connecte)

        expect(page).to have_no_css("#page_title")
        titre = I18n.t("admin.comptes.show.titre", prenom: compte_connecte.prenom)
        expect(page).to have_css("#main_content h1", text: titre.tr("\u00A0\u202F", " "))
      end
    end

    describe 'Je peux voir le champ Accès dans le formulaire' do
      it "n'apparaît pas pour mon compte" do
        visit edit_admin_compte_path(compte_connecte)

        expect(page).not_to have_content 'Accès'
        expect(page).not_to have_content 'Autorisé'
        expect(page).not_to have_content 'Refusé'
      end

      it 'apparaît pour un autre compte' do
        visit edit_admin_compte_path(collegue)

        expect(page).to have_content 'Accès'
        expect(page).to have_content 'Autorisé'
        expect(page).to have_content 'Refusé'
      end
    end

    describe 'Refuser un collègue conseiller' do
      before do
        visit edit_admin_compte_path(collegue)
        choose 'Refusé'
        click_on 'Modifier'
      end

      it { expect(collegue.reload.validation_refusee?).to be true }
    end

    describe 'Je vois les informations d\'un collègue' do
      it do
        visit admin_compte_path(collegue)

        expect(page).not_to have_content 'Bonjour Collègue !'
        expect(page).not_to have_content 'Ici vous pouvez gérer votre compte et ' \
                                         'vos informations personnelles.'
      end
    end

    describe 'Ajouter un nouveau superadmin' do
      it do
        visit new_admin_compte_path
        expect do
          fill_in :compte_prenom, with: 'Jane'
          fill_in :compte_nom, with: 'Doe'
          fill_in :compte_email, with: 'jeanmarc@exemple.fr'
          select 'Superadmin'
          options = [ '', 'Conseiller', 'Admin', 'Chargé de Mission Régionale', 'Superadmin',
                     'Compte générique' ]
          expect(page).to have_select(:compte_role, options: options)
          select 'Ma structure'
          fill_in :compte_password, with: 'billyJoel123$$$'
          fill_in :compte_password_confirmation, with: 'billyJoel123$$$'
          click_on 'Créer un compte'
        end.to change(Compte, :count)
        compte = Compte.last
        expect(compte.structure).to eq ma_structure
        expect(compte.etape_inscription).to eq 'complet'
      end
    end

    describe 'Ajouter un nouveau sans structure' do
      it do
        visit new_admin_compte_path
        expect do
          fill_in :compte_prenom, with: 'Jane'
          fill_in :compte_nom, with: 'Doe'
          fill_in :compte_email, with: 'jeanmarc@exemple.fr'
          fill_in :compte_password, with: 'billyJoel123$$$'
          fill_in :compte_password_confirmation, with: 'billyJoel123$$$'
          click_on 'Créer un compte'
        end.to change(Compte, :count)
        compte = Compte.last
        expect(compte.structure).to be_nil
        expect(compte.etape_inscription).to eq 'recherche_structure'
      end
    end

    describe 'mettre à jour sans mot de passe' do
      let!(:compte) { create :compte, prenom: 'John' }

      it do
        visit edit_admin_compte_path(compte)
        fill_in :compte_prenom, with: 'David'
        click_on 'Modifier'
        expect(compte.reload.prenom).to eq 'David'
      end
    end
  end

  context "en admin d'une structure" do
    let(:compte_connecte) do
      create :compte_admin, structure: ma_structure
    end

    describe "modifier les informations d'un collègue" do
      it do
        visit edit_admin_compte_path(collegue)
        select 'Admin'
        options = [ '', 'Admin', 'Conseiller' ]
        expect(page).to have_select(:compte_role, options: options)
        expect(page).to have_content 'Accès'

        click_on 'Modifier'

        expect(collegue.reload.role).to eq 'admin'
      end
    end

    describe 'ajouter un collegue' do
      before { visit new_admin_compte_path }

      it do
        fill_in :compte_prenom, with: 'Peppa'
        fill_in :compte_nom, with: 'Pig'
        fill_in :compte_email, with: 'collegue@exemple.fr'
        fill_in :compte_password, with: 'billyjoel123$$$'
        fill_in :compte_password_confirmation, with: 'billyjoel123$$$'

        expect do
          click_on 'Créer un compte'
        end.to change(Compte, :count)

        compte_cree = Compte.last
        expect(compte_cree.structure).to eq ma_structure
        expect(compte_cree.role).to eq 'conseiller'
        expect(compte_cree.etape_inscription).to eq 'complet'
      end
    end

    describe 'Refuser un collègue conseiller' do
      before do
        visit edit_admin_compte_path(collegue)
        choose 'Refusé'
        click_on 'Modifier'
      end

      it { expect(collegue.reload.validation_refusee?).to be true }
    end

    describe "modifier le mot de passe d'un collègue" do
      before do
        visit edit_admin_compte_path(collegue)
      end

      it { expect(page).not_to have_content('Mot de passe') }
    end

    describe 'lorsque je clique sur le bouton annuler du formulaire' do
      it 'annule une création de compte' do
        visit new_admin_compte_path
        click_on 'Annuler'

        expect(page).to have_current_path(admin_comptes_path, ignore_query: true)
      end

      it 'annule une modification' do
        visit edit_admin_compte_path(compte_connecte)
        click_on 'Annuler'

        expect(page).to have_current_path(admin_compte_path(compte_connecte), ignore_query: true)
      end
    end
  end

  context 'en conseiller' do
    let(:compte_connecte) do
      create :compte_conseiller, structure: ma_structure, email: 'compte.conseiller@gmail.com'
    end

    describe 'je vois mes collègues' do
      let(:autre_structure) { create :structure_locale, :avec_admin }
      let!(:inconnu) do
        create :compte_conseiller, structure: autre_structure, email: 'inconnu@structure'
      end

      before { visit admin_comptes_path }

      it do
        expect(page).to have_content 'compte.conseiller@gmail.com'
        expect(page).to have_content 'collegue@structure'
        expect(page).not_to have_content 'inconnu@structure'
      end
    end

    describe 'modifier mes informations' do
      before do
        visit edit_admin_compte_path(compte_connecte)
        fill_in :compte_prenom, with: 'Robert'
        fill_in :compte_password, with: 'new_password123$$$'
        fill_in :compte_password_confirmation, with: 'new_password123$$$'
        click_on 'Modifier'
      end

      it do
        compte_connecte.reload
        expect(compte_connecte.prenom).to eq 'Robert'
        fill_in :compte_email, with: 'new_password'
        fill_in :compte_password, with: 'new_password123$$$'
        click_on 'Se connecter'
      end
    end

    describe 'champs mot de passe' do
      it "utilise PasswordInputComponent" do
        visit edit_admin_compte_path(compte_connecte)

        expect(page).to have_field('compte_password-show', type: 'checkbox')
        expect(page).to have_field('compte_password_confirmation-show', type: 'checkbox')
      end
    end

    describe 'mise à jour du statut de validation' do
      it 'ne voit pas les champs Statut et Rôle' do
        visit edit_admin_compte_path(compte_connecte)

        expect(page).not_to have_content('Accès')
        expect(page).not_to have_content('Autorisé')
        expect(page).not_to have_content('Refusé')
        expect(page).not_to have_content('Conseiller')
      end
    end
  end

  describe '#show' do
    let(:compte_connecte) { compte_superadmin }

    context "quand le compte connecté a fait une demande pour changer d'email" do
      before do
        compte_connecte.update unconfirmed_email: 'nouvel-email@exemple.fr'
        visit admin_compte_path(compte_connecte)
      end

      it { expect(page).to have_content(/nouvel-email@exemple.fr/) }

      it do
        expect(page).to have_content(/Consultez votre boîte de réception,/)
      end
    end

    describe "pour un compte connecté qui n'a jamais été confirmé" do
      before { compte_connecte.update confirmed_at: nil }

      context 'quand je suis sur la show de mon compte' do
        before { visit admin_compte_path(compte_connecte) }

        it { expect(page).to have_content(/Confirmez votre adresse email/) }

        it 'redirige vers la page de renvoi des instructions avec mon adresse email pré-rempli' do
          click_on 'Renvoyer les instructions'

          expect(page).to have_current_path(
            new_compte_confirmation_path(email: compte_connecte.email_a_confirmer)
          )
        end
      end

      context "quand je suis sur la show d'un autre compte" do
        before { visit admin_compte_path(collegue) }

        it { expect(page).not_to have_content(/Confirmez votre adresse email/) }
      end

      context "quand l'email du compte d'un collègue a été modifié" do
        before do
          collegue.update(unconfirmed_email: 'new_email@test.com')
          visit admin_compte_path(collegue)
        end

        it { expect(page).to have_content(/Une demande de modification d’email a été effectuée./) }
      end
    end

    describe "quand le compte connecté visite la page compte d'un collègue non confirmé" do
      before do
        collegue.update confirmed_at: nil
        visit admin_compte_path(collegue)
      end

      it "redirige vers la page de renvoi des instructions avec l'adresse email pré-rempli" do
        click_on 'Renvoyer l’email de confirmation'

        expect(page).to have_current_path(
          new_compte_confirmation_path(email: collegue.email_a_confirmer)
        )
      end
    end
  end
end

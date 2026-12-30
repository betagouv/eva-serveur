require 'rails_helper'

describe 'Dashboard', type: :feature do
  let!(:ma_structure) { create :structure_locale, :avec_admin }
  let!(:compte) { create :compte_superadmin, structure: ma_structure, cgu_acceptees: true }

  before { connecte(compte) }

  context "quand les CGU n'ont pas encore été acceptées" do
    before { compte.update(cgu_acceptees: nil) }

    it "affiche la modal d'acceptation des CGU" do
      visit admin_path
      expect(page).to have_content("Conditions Générales d'Utilisation")
      click_on 'J’ai lu et j’accepte les CGU'
      expect(compte.reload.cgu_acceptees).to be(true)
    end
  end

  context 'quand il y a des comptes en attente pour ma structure' do
    before { create :compte_conseiller, statut_validation: :en_attente, structure: ma_structure }

    it "affiche un message d'alerte" do
      visit admin_path
      expect(page).to have_content("Des demandes d'accès sont en attente de validation.")
    end
  end

  context 'quand je suis avec un compte sans structure' do
    let!(:compte) do
      create :compte_conseiller, :en_attente, structure: nil
    end

    it 'Affiche le tutoriel sans le bouton quitter' do
      visit admin_path
      expect(page).not_to have_content('Débutez eva')
      expect(page).not_to have_content('Quitter le tutoriel')
    end
  end

  context 'quand je suis avec un compte avec une structure' do
    let!(:compte) do
      create :compte_conseiller, statut_validation: :acceptee, structure: ma_structure
    end

    it 'affiche le tutoriel avec un bouton quitter' do
      visit admin_path
      expect(page).to have_content('Débutez eva')
      expect(page).to have_content('Quitter le tutoriel')
    end

    it 'peut quitter le mode tutoriel' do
      expect do
        visit admin_path
        click_on 'Quitter le tutoriel'
      end.to change { compte.reload.mode_tutoriel }.from(true).to(false)
      expect(page).not_to have_content('Quitter le tutoriel')
    end

    context "je n'ai pas encore créé de campagne" do
      it "affiche l'étape création de campagne" do
        visit admin_path
        expect(page).to have_content('Bienvenue sur eva')
        expect(page).to have_content('Créez votre campagne')
        expect(page).not_to have_content('Testez votre campagne')
      end
    end

    context "j'ai créé une campagne mais je n'ai pas fait d'évaluation" do
      let!(:campagne) { create :campagne, compte: compte }

      it "affiche l'étape test de campagne" do
        visit admin_path
        expect(page).not_to have_content('Créez votre campagne')
        expect(page).to have_content('Testez votre campagne')
        expect(page).not_to have_content('Organisez votre première session')
      end
    end

    context "j'ai créé une campagne et j'ai fait une évaluation" do
      let!(:campagne) { create :campagne, compte: compte }
      let!(:evaluation) { create_list :evaluation, 1, :eva, campagne: campagne }

      it "affiche l'étape valider son email" do
        visit admin_path
        expect(compte.confirmed?).to be false
        expect(compte.unconfirmed_email).to be_nil
        expect(page).not_to have_content('Testez votre campagne')
        expect(page).to have_content('Confirmez votre adresse email')
        expect(page).not_to have_content('Testez votre campagne')
      end

      it "redirige vers la page de renvoi des instructions avec l'email pré-rempli" do
        visit admin_path
        click_on 'Renvoyer les instructions'

        expect(page).to have_current_path(
          new_compte_confirmation_path(email: compte.email_a_confirmer)
        )
      end
    end

    context "après l'étape de confirmation d'email" do
      let!(:campagne) { create :campagne, compte: compte }
      let!(:evaluation) { create_list :evaluation, 1, :eva, campagne: campagne }

      before { compte.update(confirmed_at: Time.zone.today) }

      it "affiche l'étape organiser 4 passations" do
        visit admin_path
        expect(page).not_to have_content('Confirmez votre email')
        expect(page).to have_content('Organisez 4 passations')
        expect(page).not_to have_content('fin')
      end
    end

    context "j'ai déjà créé une campagne et j'ai au moins 4 évaluations" do
      let!(:campagne) { create :campagne, compte: compte }
      let!(:evaluation) { create_list :evaluation, 4, :eva, campagne: campagne }

      before { compte.update(confirmed_at: Time.zone.today) }

      it "affiche l'écran de fin" do
        visit admin_path
        expect(page).to have_content('Vous êtes prêt à utiliser eva')
        expect do
          click_on 'Fermer le tutoriel'
        end.to change { compte.reload.mode_tutoriel }.from(true).to(false)
        expect(page).not_to have_content('Vous êtes prêt à utiliser eva')
      end
    end
  end

  context 'quand je ne suis pas en mode tutoriel' do
    context 'affiche le message de validation en attente' do
      let!(:compte_support) do
        create :compte,
               nom: 'Ma structure',
               prenom: 'Véronique',
               email: Eva::EMAIL_SUPPORT
      end

      before do
        compte.update(mode_tutoriel: false)
        compte.validation_en_attente!
        visit admin_path
      end

      it do
        expect(page).to have_content("Elle va bientôt vous permettre d'utiliser Eva")
        expect(page).to have_content("eva@anlci.gouv.fr")
      end
    end

    context "quand une de mes dernières évaluations est en difficulté en compétences de base" do
      let!(:campagne) { create :campagne, compte: compte }
      let!(:evaluation) do
        create :evaluation, :eva, campagne: campagne,
                                  synthese_competences_de_base: :illettrisme_potentiel
      end

      before { compte.update(mode_tutoriel: false) }

      it "explique la pastille par les difficultés en compétences de base" do
        visit admin_path

        within("#dernieres-evaluations") do
          texte = I18n.t("components.pastille.difficultes_competences_de_base")
          expect(page).to have_css(".fr-tooltip", text: texte, visible: :all)
        end
      end
    end
  end

  it "titre les blocs du tableau de bord en h2, sous le titre de la page" do
    create :evaluation, :eva, campagne: create(:campagne, compte: compte)

    visit admin_path

    expect(page).to have_css(".bloc-evaluations h2",
                             text: I18n.t("admin.dashboard.eva.bloc_evaluations.titre"))
    titre_suivi = I18n.t("admin.dashboard.mise_en_action.suivi_beneficiaires.titre")
    expect(page).to have_css(".suivi-beneficiaires h2", text: titre_suivi)
  end

  context "quand il n'y a pas de compte en attente pour ma structure" do
    it "n'affiche pas de message d'alerte" do
      visit admin_path
      expect(page).not_to have_content("Des demandes d'accès sont en attente de validation.")
    end
  end

  context 'quand mon compte est un compte générique' do
    let!(:compte) { create :compte_generique, structure: ma_structure }

    it "affiche un message d'incitation à créer un compte personnel" do
      visit admin_path
      expect(page).to have_content(
        'Pour des questions relatives au RGPD ainsi que pour plus de fluidité, ' \
        'les accompagnants qui utilisent eva doivent maintenant créer des comptes individuels.'
      )
    end

    it "affiche le lien de création du compte personnel" do
      visit admin_path
      lien = new_admin_compte_path(compte: { statut_validation: "acceptee" })
      expect(page).to have_link(href: lien)
    end
  end

  context "quand une annonce générale est affichée" do
    before { AnnonceGenerale.create!(texte: "Maintenance prévue ce soir", afficher: true) }

    it "affiche le texte de l'annonce sans balise" do
      visit admin_path
      expect(page).to have_content("Maintenance prévue ce soir")
      expect(page).not_to have_content("<span>")
    end
  end

  context "quand le compte n'a pas d'id_pro_connect et doit compléter l'inscription" do
    context "quand l'étape d'inscription est 'preinscription'" do
      let!(:compte) do
        create :compte_conseiller,
               structure: nil,
               id_pro_connect: nil,
               statut_validation: :en_attente,
               etape_inscription: 'preinscription',
               cgu_acceptees: true
      end

      it "redirige vers la page d'informations du compte" do
        visit admin_path
        expect(page).to have_current_path(inscription_informations_compte_path)
      end
    end

    context "quand l'étape d'inscription est 'recherche_structure'" do
      let!(:compte) do
        create :compte_conseiller,
               structure: nil,
               id_pro_connect: nil,
               statut_validation: :en_attente,
               etape_inscription: 'recherche_structure',
               cgu_acceptees: true
      end

      it "redirige vers la page de recherche de structure" do
        visit admin_path
        expect(page).to have_current_path(inscription_recherche_structure_path)
      end
    end

    context "quand l'étape d'inscription est 'assignation_structure'" do
      let!(:compte) do
        create :compte_conseiller,
               structure: nil,
               id_pro_connect: nil,
               statut_validation: :en_attente,
               etape_inscription: 'assignation_structure',
               cgu_acceptees: true
      end

      it "redirige vers la page d'assignation de structure" do
        visit admin_path
        expect(page).to have_current_path(inscription_structure_path)
      end
    end

    context "quand l'étape est assignation_structure avec une structure déjà rattachée" do
      let!(:compte) do
        create :compte_conseiller,
               structure: ma_structure,
               id_pro_connect: nil,
               statut_validation: :acceptee,
               etape_inscription: "assignation_structure",
               cgu_acceptees: true
      end

      it "redirige vers la page de confirmation de rattachement" do
        visit admin_path
        expect(page).to have_current_path(inscription_structure_path)
      end
    end
  end

  context "quand le compte a un id_pro_connect et une inscription incomplète sans structure" do
    let!(:compte) do
      create :compte_conseiller,
             structure: nil,
             statut_validation: :en_attente,
             etape_inscription: 'preinscription',
             id_pro_connect: 'id_pro_connect_123',
             cgu_acceptees: true
    end

    it "redirige vers la reprise d'inscription" do
      visit admin_path
      expect(page).to have_current_path(inscription_informations_compte_path)
      expect(page).not_to have_css("#bloc-statistiques-dashboard-opco")
    end
  end

  context "quand l'étape d'inscription est 'complet' mais sans structure" do
    let!(:compte) do
      create :compte_conseiller,
             structure: nil,
             statut_validation: :en_attente,
             etape_inscription: "complet",
             cgu_acceptees: true
    end

    it "redirige vers la page de recherche de structure" do
      visit admin_path
      expect(page).to have_current_path(inscription_recherche_structure_path)
      expect(compte.reload.etape_inscription).to eq("recherche_structure")
    end
  end

  context "quand le compte a un id_pro_connect mais l'inscription est complète" do
    let!(:compte) do
      create :compte_conseiller,
             structure: ma_structure,
             id_pro_connect: '13002526500013',
             etape_inscription: 'complet',
             cgu_acceptees: true
    end

    it "n'effectue pas de redirection" do
      visit admin_path
      expect(page).to have_current_path(admin_dashboard_path)
      expect(page).not_to have_css("#bloc-statistiques-dashboard-opco")
    end
  end

  context "quand le compte a la vue OPCO" do
    let(:structure_opco) { create(:structure_opco) }

    let!(:compte) do
      create :compte_superadmin,
             structure: structure_opco,
             cgu_acceptees: true,
             mode_tutoriel: false
    end

    it "affiche l'iframe metabase du tableau de bord opco" do
      visit admin_path

      expect(page).to have_css("#bloc-statistiques-dashboard-opco")
    end

    it "affiche « Tableau de bord » en titre de niveau 1" do
      visit admin_path

      titre = I18n.t("admin.dashboard.bienvenue_entreprise.titre_tableau_de_bord")
      expect(page).to have_css("h1.bienvenue-entreprise__titre", text: titre)
    end
  end

  context "quand le compte est utilisateur entreprise (tableau de bord eva pro)" do
    let!(:structure_entreprise) do
      create :structure_locale,
             type_structure: "entreprise",
             usage: AvecUsage::USAGE_EVAPRO,
             code_postal: "75012"
    end
    let!(:compte) do
      create :compte_superadmin,
             structure: structure_entreprise,
             cgu_acceptees: true,
             mode_tutoriel: false
    end
    let!(:campagne) do
      create :campagne,
             compte: compte,
             parcours_type: create(:parcours_type, type_de_programme: :diagnostic_entreprise)
    end
    let!(:beneficiaire_complete) { create :beneficiaire, nom: "Dupont Complet" }
    let!(:beneficiaire_incomplete) { create :beneficiaire, nom: "Martin Incomplet" }
    let!(:evaluation_complete) do
      create :evaluation,
             :evapro,
             campagne: campagne,
             beneficiaire: beneficiaire_complete,
             completude: :complete
    end
    let!(:evaluation_incomplete) do
      create :evaluation,
             campagne: campagne,
             beneficiaire: beneficiaire_incomplete,
             completude: :incomplete
    end

    it "affiche dans « Réponses collectées » uniquement les évaluations complètes" do
      visit admin_path
      expect(page).to have_current_path(admin_dashboard_path)
      expect(page).to have_content("Réponses collectées")
      expect(page).not_to have_css("#bloc-statistiques-dashboard-opco")
      within(".cinq-dernieres-evaluations") do
        expect(page).to have_content("Dupont Complet")
        expect(page).not_to have_content("Martin Incomplet")
      end
    end

    it "affiche « Tableau de bord » en titre de niveau 1 après une première réponse" do
      partie = create :partie, evaluation: evaluation_complete
      create :evenement_reponse, partie: partie, donnees: { reponse: "oui" }

      visit admin_path

      titre = I18n.t("admin.dashboard.bienvenue_entreprise.titre_tableau_de_bord")
      expect(page).to have_css("h1.bienvenue-entreprise__titre", text: titre)
    end

    it "titre les blocs en h2 et les questionnaires en h3" do
      partie = create :partie, evaluation: evaluation_complete
      create :evenement_reponse, partie: partie, donnees: { reponse: "oui" }

      visit admin_path

      %w[cinq-dernieres-evaluations bloc-questionnaires-entreprise
         bloc-opco-entreprise].each do |bloc|
        expect(page).to have_css("h2.#{bloc}__titre")
      end
      expect(page).to have_css("h3.diagnostique-contenu__titre")
    end

    it "affiche les boutons d'invitation qui ouvrent la modale d'envoi" do
      visit admin_path

      expect(page).to have_button("Inviter mes collègues")
      expect(page).to have_selector("*", text: "Inviter quelqu'un", visible: :all)
      expect(page).to have_field("invitation_email", visible: :all)
    end

    it "affiche la section pour lancer un diagnostic" do
      visit admin_path

      expect(page).to have_css(".bloc-questionnaires-entreprise")
    end

    it "n'affiche pas la colonne structure dans « Réponses collectées »" do
      visit admin_path

      within(".cinq-dernieres-evaluations") do
        expect(page).not_to have_content(
          I18n.t("admin.dashboard.cinq_dernieres_evaluations.colonne_structure")
        )
      end
    end
  end

  describe "compte en attente ou refusé" do
    let!(:compte) do
      create :compte_superadmin, structure: structure, cgu_acceptees: true, mode_tutoriel: false
    end

    before do
      create :compte_admin, structure: structure
      create :compte, email: Eva::EMAIL_SUPPORT
    end

    shared_examples "un message titré en h1, sans le titre du tableau de bord" do
      { validation_en_attente!: "validation_necessaire",
        validation_refusee!: "validation_refusee" }.each do |changement, message|
        it "avec #{message}" do
          compte.public_send(changement)
          visit admin_path

          expect(page).to have_no_css("#page_title")
          titre = I18n.t("admin.dashboard.#{message}.titre")
          expect(page).to have_css("#main_content h1", count: 1, text: titre)
        end
      end
    end

    context "avec EVA" do
      let(:structure) { create :structure_locale }

      it_behaves_like "un message titré en h1, sans le titre du tableau de bord"
    end

    context "avec EVA Pro" do
      let(:structure) do
        create :structure_locale, type_structure: "entreprise", usage: AvecUsage::USAGE_EVAPRO
      end

      it_behaves_like "un message titré en h1, sans le titre du tableau de bord"
    end

    context "avec la vue OPCO" do
      let(:structure) { create :structure_opco }

      it_behaves_like "un message titré en h1, sans le titre du tableau de bord"
    end
  end

  context "quand le compte est rattaché à une structure administrative Evapro" do
    let!(:structure_administrative) do
      create :structure_administrative, usage: AvecUsage::USAGE_EVAPRO
    end
    let!(:compte) do
      create :compte_admin, structure: structure_administrative, mode_tutoriel: false
    end
    let!(:structure_entreprise) do
      create :structure_locale,
             type_structure: "entreprise",
             usage: AvecUsage::USAGE_EVAPRO,
             parent: structure_administrative
    end
    let!(:compte_entreprise) { create :compte_admin, structure: structure_entreprise }
    let!(:campagne) do
      create :campagne,
             compte: compte_entreprise,
             parcours_type: create(:parcours_type, type_de_programme: :diagnostic_entreprise)
    end

    it "affiche le message de bienvenue en titre de niveau 1" do
      visit admin_path

      titre = I18n.t("admin.dashboard.bienvenue_entreprise.titre")
      expect(page).to have_css("h1.bienvenue-entreprise__titre", text: titre)
    end

    it "masque la section pour lancer un diagnostic" do
      visit admin_path

      expect(page).to have_current_path(admin_dashboard_path)
      expect(page).not_to have_css(".bloc-questionnaires-entreprise")
    end

    it "affiche le nom de la structure dans « Réponses collectées »" do
      create :evaluation, :evapro, campagne: campagne, completude: :complete

      visit admin_path

      within(".cinq-dernieres-evaluations") do
        expect(page).to have_content(
          I18n.t("admin.dashboard.cinq_dernieres_evaluations.colonne_structure")
        )
        expect(page).to have_content(structure_entreprise.nom)
      end
    end
  end

  context "accompagnement des bénéficiaires" do
    let(:campagne) { create :campagne, compte: compte }
    let(:passer) { I18n.t("suivi_accompagnement_illettrisme.passer") }

    before { Bullet.enable = false }

    after { Bullet.enable = true }

    context "avec plusieurs personnes à renseigner" do
      let!(:premiere) do
        create :evaluation, :eva, :a_renseigner, campagne: campagne, created_at: 1.day.ago
      end

      let!(:seconde) do
        create :evaluation, :eva, :a_renseigner, campagne: campagne, created_at: 2.days.ago
      end

      it "propose de passer à une autre personne" do
        visit admin_dashboard_path

        expect(page).to have_link(passer, href: admin_dashboard_path(apres: premiere.id))
      end

      it "affiche la personne suivante sans enregistrer de réponse pour la précédente" do
        visit admin_dashboard_path
        click_link passer

        expect(page).to have_css(".entete-mise-en-action__nom", text: seconde.beneficiaire.nom)
        expect(MiseEnAction.count).to eq(0)
      end

      it "revient à la première personne depuis la dernière" do
        visit admin_dashboard_path(apres: premiere.id)
        expect(page).to have_css(".entete-mise-en-action__nom", text: seconde.beneficiaire.nom)
        click_link passer

        expect(page).to have_css(".entete-mise-en-action__nom", text: premiere.beneficiaire.nom)
      end

      context "quand le conseiller vient de répondre pour une personne" do
        let(:repondue) do
          create :evaluation, :eva, :a_renseigner, :avec_mise_en_action,
                 campagne: campagne, created_at: 36.hours.ago
        end

        it "propose la personne qui la suivait" do
          visit admin_dashboard_path(suivi_enregistre: repondue.id)

          expect(page).to have_css(".suivi-accompagnement-illettrisme",
                                   text: seconde.beneficiaire.nom)
        end
      end
    end

    context "avec une seule personne à renseigner" do
      before { create :evaluation, :eva, :a_renseigner, campagne: campagne }

      it "ne propose pas de passer à une autre personne" do
        visit admin_dashboard_path

        expect(page).to have_css(".suivi-accompagnement-illettrisme")
        expect(page).to have_no_link(passer)
      end
    end

    context "sans personne à renseigner" do
      before do
        create :evaluation, :eva, :a_renseigner, :avec_mise_en_action, campagne: campagne
      end

      it "indique que tout est à jour" do
        visit admin_dashboard_path

        expect(page).to have_content(I18n.t("admin.dashboard.mise_en_action.tout_a_jour.titre"))
        expect(page).to have_no_link(passer)
      end
    end

    context "sans aucune évaluation en illettrisme potentiel" do
      before { create :evaluation, :eva, campagne: campagne }

      it "propose de trouver une solution d'accompagnement" do
        visit admin_dashboard_path

        cle = "admin.dashboard.mise_en_action.aucun_illettrisme"
        expect(page).to have_content(I18n.t("#{cle}.titre"))
        expect(page).to have_content(I18n.t("#{cle}.description"))
        expect(page).to have_no_content(
          I18n.t("admin.dashboard.mise_en_action.tout_a_jour.titre")
        )
        lien = find_link(I18n.t("#{cle}.lien"))
        expect(lien[:href]).to eq(I18n.t("banniere_solutions_illettrisme.lien"))
        expect(lien[:target]).to eq("_blank")
        expect(page).to have_css(".suivi-aucun-illettrisme img[alt='']")
      end
    end
  end
end

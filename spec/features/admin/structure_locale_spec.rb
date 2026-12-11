require 'rails_helper'

describe 'Admin - Structure locale', type: :feature do
  describe 'en tant que superadmin' do
    before { se_connecter_comme_superadmin }

    describe 'index' do
      let!(:structure) { create :structure_locale, nom: 'Ma structure' }

      before { visit admin_structures_locales_path }

      it { expect(page).to have_content 'Ma structure' }

      it "remplace le panneau latéral par la barre de filtres au-dessus du tableau" do
        expect(page).not_to have_css("#sidebar")
        expect(page).to have_css(
          "#structures-filtres + [data-filtres-liste-zone=resultats] > .fr-table"
        )
        %w[type_structure usage region periode].each do |filtre|
          expect(page).to have_css("button.fr-btn--tertiary",
                                   text: I18n.t("admin.structures.filtres.#{filtre}"))
        end
      end

      it "cherche le type de structure dans une liste déroulante" do
        within("#filtre-type-structure") do
          libelle = I18n.t("admin.structures.filtres.rechercher_type_structure")
          expect(page).to have_css("label[for='filtre-type-structure-recherche']",
                                   text: libelle, visible: :all)
          options = JSON.parse(find("[data-filtre-recherche]", visible: :all)["data-options"])
          expect(options).to include(
            { "id" => "GRETA",
              "libelle" => I18n.t("activerecord.attributes.structure.type_structure.GRETA") }
          )
          expect(page).to have_field("q[type_structure_eq]", type: :hidden)
        end
      end

      it "propose l'export xls et les statistiques sous le tableau, avec les filtres" do
        visit admin_structures_locales_path(q: { usage_in: [ AvecUsage::USAGE_EVA ] })

        within("#structures-component .fr-table__footer--end") do
          expect(page).to have_link(I18n.t("active_admin.action_items.telechargement_xls.libelle"),
                                    href: /\.xls\?.*usage_in/)
          expect(page).to have_link(I18n.t("active_admin.resource.index.stats"))
        end
      end

      it "place le bouton de création à droite du titre" do
        expect(page).to have_css("#titlebar_right a.fr-btn.fr-btn--primary.fr-btn--sm",
                                 text: I18n.t("admin.structures.titre.nouvelle"))
        expect(page).to have_css("#structures thead th", text: "Code postal")
        click_link I18n.t("admin.structures.titre.nouvelle")
        expect(page).to have_current_path(new_admin_structure_locale_path)
      end

      describe "barre de filtres" do
        let!(:mission_locale) do
          create :structure_locale, nom: "Mission locale Épinal", type_structure: "mission_locale",
                                    usage: AvecUsage::USAGE_EVA
        end
        let!(:greta) do
          create :structure_locale, nom: "GRETA Rennes", type_structure: "GRETA",
                                    usage: AvecUsage::USAGE_EVAPRO
        end

        before do
          structure.update_columns(usage: AvecUsage::USAGE_EVAPRO, type_structure: "SMA",
                                   region: "Normandie", created_at: Date.new(2023, 1, 1))
          mission_locale.update_columns(region: "Grand Est", created_at: Date.new(2025, 3, 1))
          greta.update_columns(region: "Bretagne", created_at: Date.new(2024, 6, 1))
          visit admin_structures_locales_path
        end

        it "recherche par nom, sans tenir compte des accents" do
          fill_in I18n.t("admin.structures.filtres.rechercher"), with: "epinal"
          click_button I18n.t("admin.structures.filtres.lancer_recherche")

          expect(page).to have_content "Mission locale Épinal"
          expect(page).not_to have_content "GRETA Rennes"
          expect(page).to have_content I18n.t("admin.structures.liste.nombre_structures", count: 1)
        end

        it "filtre par type de structure, usage, région et période" do
          {
            { type_structure_eq: "GRETA" } => "GRETA Rennes",
            { usage_in: [ AvecUsage::USAGE_EVA ] } => "Mission locale Épinal",
            { region_in: [ "Grand Est" ] } => "Mission locale Épinal",
            { created_at_gteq: "2024-01-01", created_at_lteq: "2024-12-31" } => "GRETA Rennes"
          }.each do |q, attendue|
            visit admin_structures_locales_path(q: q)

            expect(page).to have_content attendue
            autres = [ "Mission locale Épinal", "GRETA Rennes", "Ma structure" ] - [ attendue ]
            autres.each { expect(page).not_to have_css("#structures a", text: it) }
          end
        end

        it "cumule les filtres et affiche un message sans résultat" do
          visit admin_structures_locales_path(q: { usage_in: [ AvecUsage::USAGE_EVA ],
                                                   region_in: [ "Bretagne" ] })

          expect(page).to have_content I18n.t("components.tableau.aucun_resultat")
        end

        it "garde les filtres après un tri" do
          visit admin_structures_locales_path(q: { usage_in: [ AvecUsage::USAGE_EVAPRO ] })
          within("#structures th", text: StructureLocale.human_attribute_name(:nom)) { click_link }

          expect(page).to have_current_path(/usage_in/)
          expect(page).to have_content "GRETA Rennes"
          expect(page).not_to have_content "Mission locale Épinal"
        end

        it "affiche les filtres en tags et les réinitialise" do
          visit admin_structures_locales_path(q: { region_in: [ "Grand Est" ] })
          expect(page).to have_css(".fr-tag", text: I18n.t("admin.structures.filtres.tags.region",
                                                           valeur: "Grand Est"))

          click_link I18n.t("admin.filtres_liste.reinitialiser")

          expect(page).to have_content "GRETA Rennes"
          expect(page).not_to have_css(".fr-tag")
        end

        it "propose les régions des structures locales" do
          expect(page).to have_field("Grand Est", type: :checkbox, visible: :all)
          expect(page).to have_field("Bretagne", type: :checkbox, visible: :all)
        end
      end

      describe 'colonne usage' do
        let!(:structure) { create :structure_locale, :eva_pro }

        it "affiche l'usage traduit dans un badge" do
          expect(page).to have_css(
            "td .fr-badge:not(.fr-badge--blue-cumulus)",
            text: I18n.t("activerecord.attributes.structure.usage.evapro")
          )
        end
      end

      describe 'export xls' do
        let(:opco) { create :opco, nom: 'OPCO Export' }
        let(:structure_referente) { create :structure_administrative, nom: 'Référente' }
        let!(:structure) do
          create :structure_locale, :eva_pro, opco: opco, siret: '85170326400024',
                                              structure_referente: structure_referente
        end
        let(:feuille) { Spreadsheet.open(StringIO.new(page.body)).worksheet(0) }

        before { visit admin_structures_locales_path(format: :xls) }

        def valeur_colonne(colonne)
          entete = I18n.t!(colonne, scope: %i[active_admin xls structure_locale])
          ligne = feuille.rows.find { |l| l.to_a.include?(structure.nom) }
          ligne[feuille.row(0).to_a.index(entete)]
        end

        it "traduit les entêtes de colonnes" do
          entetes = %i[nom structure_referente siret code_postal region type_structure usage
                       opco nombre_evaluations date_derniere_evaluation
                       created_at].map do |colonne|
            I18n.t!(colonne, scope: %i[active_admin xls structure_locale])
          end
          expect(feuille.row(0).to_a).to eq entetes
        end

        it "contient l'usage traduit" do
          expect(valeur_colonne(:usage))
            .to eq I18n.t("activerecord.attributes.structure.usage.evapro")
        end

        it "contient le nom de la structure référente, le SIRET et le nom de l'OPCO" do
          expect(valeur_colonne(:structure_referente)).to eq 'Référente'
          expect(valeur_colonne(:siret)).to eq '85170326400024'
          expect(valeur_colonne(:opco)).to eq 'OPCO Export'
        end

        def nombre_requetes_export
          requetes = 0
          callback = lambda do |_name, _start, _finish, _id, payload|
            requetes += 1 unless payload[:cached] || %w[SCHEMA TRANSACTION].include?(payload[:name])
          end
          ActiveSupport::Notifications.subscribed(callback, "sql.active_record") do
            visit admin_structures_locales_path(format: :xls)
          end
          requetes
        end

        it "ne fait pas de requête par structure exportée" do
          nombre_requetes_initial = nombre_requetes_export
          2.times do
            create :structure_locale, :eva_pro,
                   structure_referente: create(:structure_administrative)
          end

          expect(nombre_requetes_export).to eq nombre_requetes_initial
        end
      end
    end

    describe 'show' do
      let!(:structure) do
        create :structure_locale, :avec_admin, nom: 'Ma structure', type_structure: 'mission_locale'
      end
      let!(:compte) do
        create :compte, structure: structure, statut_validation: statut_validation,
               role: :conseiller
      end
      let(:statut_validation) { :en_attente }

      before { visit admin_structure_locale_path(structure) }

      describe 'Ma structure' do
        it { expect(page).to have_content structure.nom }

        it do
          message = 'Ici vous pouvez gérer votre structure et vos collègues ayant accès à eva.'
          expect(page).to have_content message
        end
      end

      describe "invitation d'un collègue" do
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
      end

      describe "blocs statistiques" do
        context "quand la structure locale n'est pas EVAPRO" do
          let!(:structure) do
            create(
              :structure_locale,
              :avec_admin,
              :beneficiaire
            )
          end

          it "affiche le bloc statistiques standard et pas le bloc opco" do
            visit admin_structure_locale_path(structure)

            expect(page).to have_css("#bloc-statistiques")
            expect(page).not_to have_css("#bloc-statistiques-opco")
          end
        end

        context "quand la structure locale est EVAPRO" do
          let!(:structure) do
            create(
              :structure_locale,
              :avec_admin,
              :eva_pro
            )
          end

          it "n'affiche aucun des deux blocs statistiques" do
            visit admin_structure_locale_path(structure)

            expect(page).not_to have_css("#bloc-statistiques")
            expect(page).not_to have_css("#bloc-statistiques-opco")
          end
        end
      end

      describe "usage" do
        before { visit admin_structure_locale_path(structure) }

        context "quand la structure est Evapro" do
          let!(:structure) { create :structure_locale, :avec_admin, :eva_pro }

          it "affiche l'usage traduit dans un badge gris" do
            expect(page).to have_css(
              ".fr-badge:not(.fr-badge--blue-cumulus)",
              text: I18n.t("activerecord.attributes.structure.usage.evapro")
            )
          end
        end

        context "quand la structure est Eva" do
          let!(:structure) { create :structure_locale, :avec_admin, :beneficiaire }

          it "affiche l'usage traduit dans un badge bleu" do
            expect(page).to have_css(
              ".fr-badge.fr-badge--blue-cumulus",
              text: I18n.t("activerecord.attributes.structure.usage.eva")
            )
          end
        end
      end

      describe "bloc membres - invitation" do
        it "affiche le bouton envoyer une invitation" do
          visit admin_structure_locale_path(structure)

          expect(page).to have_content("Inviter mes collègues")
        end
      end
    end

    describe 'create' do
      it do
        visit new_admin_structure_locale_path
        expect(page).to have_link('Annuler')
      end

      it 'créé une structure local si on rempli tous les champs' do
        visit new_admin_structure_locale_path
        fill_in :structure_locale_nom, with: 'Captive'
        select 'Mission locale'
        fill_in :structure_locale_code_postal, with: '92100'
        fill_in :structure_locale_siret, with: '12345678901234'
        click_on 'Créer une structure'

        structure = Structure.order(:created_at).last
        expect(structure.nom).to eq 'Captive'
        expect(structure.type_structure).to eq 'mission_locale'
        expect(structure.code_postal).to eq '92100'
      end

      it "crée une structure Entreprise" do
        opco = create(:opco, nom: 'OPCO Mobilité', financeur: true, idcc: [ "0003" ])
        # Mocker MiseAJourSiret pour retourner un IDCC qui correspond à OPCO Mobilité (IDCC 3)
        allow(MiseAJourSiret).to receive(:new) do |structure|
          mise_a_jour = instance_double(MiseAJourSiret)
          allow(mise_a_jour).to receive(:verifie_et_met_a_jour) do
            structure.statut_siret = true
            structure.date_verification_siret = Time.current
            structure.code_naf = "53.10Z"
            structure.idcc = [ "3" ] # IDCC 3, normalise 0003 dans le service -> OPCO Mobilité
            true
          end
          mise_a_jour
        end

        visit new_admin_structure_locale_path
        fill_in :structure_locale_nom, with: 'Entreprise test'
        select 'Entreprise'
        choose I18n.t('activerecord.attributes.structure.usage.evapro')
        fill_in :structure_locale_code_postal, with: '92100'
        fill_in :structure_locale_siret, with: '12345678901234'
        click_on 'Créer une structure'

        structure = Structure.order(:created_at).last
        expect(structure.nom).to eq 'Entreprise test'
        expect(structure.opco).to eq(opco)
        expect(Campagne.count).to eq 1
      end

      it 'permet de créer une structure avec un même SIRET deja affecté' do
        create :structure_locale, siret: '12345678901234'
        visit new_admin_structure_locale_path

        fill_in :structure_locale_nom, with: 'Nouvelle structure'
        select 'Mission locale'
        fill_in :structure_locale_code_postal, with: '75012'
        fill_in :structure_locale_siret, with: '12345678901234'
        click_on 'Créer une structure'

        nouvelle_structure = Structure.order(:created_at).last
        expect(nouvelle_structure.nom).to eq 'Nouvelle structure'
        expect(nouvelle_structure.siret).to eq '12345678901234'
      end
    end

    describe 'modification' do
      before do
        create :structure_locale, siret: '12345678901234'
        structure = create :structure_locale, siret: '12345678901225'
        visit edit_admin_structure_locale_path(structure)
        fill_in :structure_locale_nom, with: 'Captive'
        select 'Mission locale'
        fill_in :structure_locale_siret, with: '12345678901234'
        fill_in :structure_locale_code_postal, with: '92100'
        click_on 'Modifier'
      end

      it do
        structure = Structure.order(:created_at).last
        expect(structure.nom).to eq 'Captive'
        expect(structure.type_structure).to eq 'mission_locale'
        expect(structure.code_postal).to eq '92100'
      end

      it 'affiche le message de succès' do
        expect(page).to have_content('Structure mise à jour avec succès')
      end
    end

    describe "modification de l'opérateur de compétences" do
      let!(:structure) { create :structure_locale, :eva_pro }
      let!(:autre_opco) { create :opco, nom: 'OPCO de destination' }

      before do
        visit edit_admin_structure_locale_path(structure)
        select 'OPCO de destination', from: :structure_locale_opco_id
        click_on 'Modifier'
      end

      it "rattache la structure au nouvel opérateur de compétences" do
        expect(structure.reload.opco).to eq autre_opco
      end
    end

    describe "modification avec un SIRET dont la vérification est indisponible" do
      let!(:structure) { create :structure_locale, siret: '12345678901225' }

      before do
        allow(MiseAJourSiret).to receive(:new) do |s|
          mise_a_jour = instance_double(MiseAJourSiret)
          allow(mise_a_jour).to receive(:verifie_et_met_a_jour) do
            s.statut_siret = false
            s.verification_siret_indisponible = true
            false
          end
          mise_a_jour
        end

        visit edit_admin_structure_locale_path(structure)
        fill_in :structure_locale_siret, with: '90813507200020'
        click_on 'Modifier'
      end

      it "affiche un message d'alerte plutôt que le message de succès" do
        expect(page).not_to have_content('Structure mise à jour avec succès')
        expect(page).to have_content(
          "Structure mise à jour, mais le SIRET n'a pas pu être vérifié"
        )
      end

      it "enregistre malgré tout la structure" do
        expect(structure.reload.siret).to eq '90813507200020'
      end
    end
  end

  describe 'usage dans l\'index selon le rôle' do
    let!(:structure) { create :structure_locale, :avec_admin, nom: 'Ma structure' }
    let(:entete_usage) { StructureLocale.human_attribute_name(:usage) }

    before do
      connecte(compte)
      visit admin_structures_locales_path
    end

    context 'en tant que chargé de mission régionale' do
      let(:compte) do
        create :compte_charge_mission_regionale, structure: structure
      end

      it { expect(page).to have_button I18n.t("admin.structures.filtres.usage") }
      it { expect(page).to have_css 'th', text: entete_usage }
    end

    context "en tant qu'admin d'une structure" do
      let(:compte) { create :compte_admin, structure: structure }

      it { expect(page).not_to have_button I18n.t("admin.structures.filtres.usage") }
      it { expect(page).not_to have_css 'th', text: entete_usage }
    end
  end

  describe 'en tant que admin' do
    let!(:structure) { create :structure_locale, siret: '12345678901234' }
    let!(:compte_admin) { create :compte_admin, structure: structure }

    before { connecte(compte_admin) }

    describe 'create' do
      it 'ne permet pas de créer une structure avec un même SIRET deja affecté' do
        visit new_admin_structure_locale_path

        expect(page).to have_content "Vous n'êtes pas autorisé à exécuter cette action"
      end
    end

    describe 'show' do
      it "affiche l'opérateur de compétences de la structure" do
        structure.update!(opco: create(:opco, nom: 'OPCO de rattachement'))
        visit admin_structure_locale_path(structure)

        expect(page).to have_content 'OPCO de rattachement'
      end
    end

    describe 'update' do
      it 'ne permet pas de modifier une structure avec un même SIRET deja affecté' do
        create :structure_locale, siret: '12345678901212'
        visit edit_admin_structure_locale_path(structure)
        fill_in :structure_locale_siret, with: '12345678901212'
        click_on 'Modifier'

        expect(page).to have_content "Ce SIRET est déjà utilisé"
      end

      it 'ne permet pas de supprimer le SIRET de sa structure' do
        visit edit_admin_structure_locale_path(structure)
        fill_in :structure_locale_siret, with: ''
        click_on 'Modifier'

        expect(page).to have_content "ne peut pas être supprimé"
        expect(structure.reload.siret).to eq '12345678901234'
      end

      it "rappelle que l'opérateur de compétences est déduit de la convention collective si vide" do
        visit edit_admin_structure_locale_path(structure)

        expect(page).to have_content(I18n.t("admin.structures_locales.form.hint_opco"))
      end

      it "permet de changer l'opérateur de compétences" do
        autre_opco = create :opco, nom: 'OPCO de destination'
        visit edit_admin_structure_locale_path(structure)
        select 'OPCO de destination', from: :structure_locale_opco_id
        click_on 'Modifier'

        expect(structure.reload.opco).to eq autre_opco
      end

      it 'permet de modifier le nom même si son SIRET est en doublon avec une autre structure' do
        doublon = build(:structure_locale, siret: '12345678901234')
        doublon.save(validate: false)
        visit edit_admin_structure_locale_path(structure)
        fill_in :structure_locale_nom, with: 'Nouveau nom'
        click_on 'Modifier'

        expect(structure.reload.nom).to eq 'Nouveau nom'
      end
    end
  end

  describe 'en tant que admin avec une structure sans siret' do
    let!(:structure_sans_siret) do
      create(:structure_locale).tap { |s| s.update_column(:siret, nil) }
    end
    let!(:compte_admin_sans_siret) { create :compte_admin, structure: structure_sans_siret }

    before { connecte(compte_admin_sans_siret) }

    it 'permet de modifier le nom sans renseigner de SIRET' do
      visit edit_admin_structure_locale_path(structure_sans_siret)
      fill_in :structure_locale_nom, with: 'Nouveau nom'
      click_on 'Modifier'

      expect(structure_sans_siret.reload.nom).to eq 'Nouveau nom'
    end
  end

  describe 'avec un compte sans structure' do
    let(:compte) { create(:compte_conseiller, :en_attente, structure: nil) }

    before { connecte(compte) }

    describe 'create' do
      before { visit new_admin_structure_locale_path }

      it { expect(page).not_to have_link('Annuler') }

      it 'assigne la structure crée au compte' do
        fill_in :structure_locale_nom, with: 'Captive'
        select 'Mission locale'
        fill_in :structure_locale_code_postal, with: '92100'
        fill_in :structure_locale_siret, with: '12345678901234'
        click_on 'Créer une structure'

        structure = Structure.order(:created_at).last
        expect(compte.reload.structure).to eq structure
      end
    end
  end

  describe "en tant que conseiller (modal d'invitation sans choix de rôle)" do
    let!(:structure) { create :structure_locale, :avec_admin, nom: "Structure conseiller" }
    let!(:compte_conseiller) { create :compte_conseiller, structure: structure }

    before { connecte(compte_conseiller) }

    it "n'affiche pas le select de rôle et crée l'invitation avec le rôle conseiller" do
      visit admin_structure_locale_path(structure)
      expect(page).to have_button("Inviter mes collègues")
      click_button "Inviter mes collègues"
      expect(page).not_to have_selector("select[id*='invitation_role']", visible: :all)
      fill_in "invitation_email", with: "invite-conseiller@eva.fr", visible: :all
      find("button", text: "Envoyer l'invitation", visible: :all).click
      expect(page).to have_content("Invitation envoyée à invite-conseiller@eva.fr.")
      invitation = Invitation.find_by(email_destinataire: "invite-conseiller@eva.fr")
      expect(invitation).to be_present
      expect(invitation.role).to eq("conseiller")
      expect(invitation.invitant).to eq(compte_conseiller)
    end
  end
end

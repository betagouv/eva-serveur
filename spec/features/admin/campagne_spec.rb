require 'rails_helper'

describe 'Admin - Campagne', type: :feature do
  let(:structure_conseiller) { create :structure_locale }
  let!(:compte_connecte) { connecte(create :compte_admin, structure: structure_conseiller) }

  describe 'index' do
    let!(:ma_campagne) do
      create :campagne, libelle: 'Amiens 18 juin', code: 'A5RC8', compte: compte_connecte
    end
    let!(:campagne) do
      autre_compte_conseiller = create :compte_admin, email: 'orga@eva.fr'
      create :campagne, libelle: 'Rouen 30 mars', code: 'A5ROUEN', compte: autre_compte_conseiller
    end

    context 'en conseiller' do
      before { visit admin_campagnes_path }

      it do
        expect(page).to have_content 'Amiens 18 juin'
        expect(page).to have_content 'A5RC8'
        expect(page).not_to have_content 'Rouen 30 mars'
      end

      it "remplace le panneau de recherche par la barre de filtres au-dessus du tableau" do
        expect(page).not_to have_css("#filters_sidebar_section")
        expect(page).to have_css(
          "#campagnes-filtres + [data-filtres-liste-zone=resultats] > .fr-table"
        )
        %w[compte periode].each do |filtre|
          expect(page).to have_css("button.fr-btn--tertiary",
                                   text: I18n.t("admin.campagnes.filtres.#{filtre}"))
        end
        expect(page).not_to have_button(I18n.t("admin.campagnes.filtres.structure"))
        expect(page).not_to have_button(I18n.t("admin.campagnes.filtres.situations"))
      end

      it "place le bouton de création à droite du titre" do
        expect(page).to have_css("#titlebar_right a.fr-btn.fr-btn--primary.fr-btn--sm",
                                 text: I18n.t("admin.campagnes.titre.nouvelle"))
      end

      it "filtre par libellé ou par code" do
        fill_in I18n.t("admin.campagnes.filtres.rechercher"), with: "amiens"
        click_button I18n.t("admin.campagnes.filtres.lancer_recherche")
        expect(page).to have_content "A5RC8"

        fill_in I18n.t("admin.campagnes.filtres.rechercher"), with: "zzz"
        click_button I18n.t("admin.campagnes.filtres.lancer_recherche")
        expect(page).not_to have_content "A5RC8"
      end

      it "rappelle la saisie quand la recherche ne trouve aucune campagne" do
        fill_in I18n.t("admin.campagnes.filtres.rechercher"), with: "zzz"
        click_button I18n.t("admin.campagnes.filtres.lancer_recherche")

        expect(page).to have_content I18n.t("admin.filtres_liste.aucun_resultat.recherche",
                                            recherche: "zzz")
      end

      it "affiche le statut de la campagne dans sa colonne" do
        ma_campagne.update!(privee: true)
        visit admin_campagnes_path

        expect(page).to have_css("#campagnes thead th",
                                 text: Campagne.human_attribute_name(:statut))
        within(find("#campagnes tr", text: "Amiens 18 juin")) do
          expect(page).to have_css(".fr-badge--success",
                                   text: I18n.t("components.statut_campagne.active"))
          expect(page).to have_css(".fr-badge", text: I18n.t("components.statut_campagne.privee"))
        end
      end
    end

    context 'en superadmin' do
      before do
        compte_connecte.update(role: 'superadmin')
        ma_campagne.update!(created_at: Date.new(2024, 6, 1))
        campagne.update!(created_at: Date.new(2025, 3, 1))
      end

      it "filtre par situation" do
        livraison = create :situation_livraison
        create :situation_configuration, campagne_id: campagne.id, situation: livraison
        visit admin_campagnes_path(q: { situation_id_in: [ livraison.id ] })

        expect(page).to have_content "Rouen 30 mars"
        expect(page).not_to have_content "Amiens 18 juin"
        expect(page).to have_css(".fr-tag", text: I18n.t("admin.campagnes.filtres.tags.situation",
                                                         valeur: livraison.libelle))
      end

      it "affiche les colonnes dans l'ordre de la maquette" do
        visit admin_campagnes_path

        titres = all("#campagnes thead th").map do |th|
          th.first(".fr-cell__title", minimum: 0)&.text || th.text.strip
        end
        attendus = %i[libelle code nombre_evaluations date_derniere_evaluation structure compte
                      created_at statut].map { |attribut| Campagne.human_attribute_name(attribut) }
        expect(titres.first(8)).to eq attendus
      end

      it "donne le texte complet du libellé de la campagne dans une info-bulle" do
        visit admin_campagnes_path

        within(find("#campagnes tr", text: "Amiens 18 juin")) do
          expect(page).to have_css("a.texte-tronque[data-info-bulle]", text: "Amiens 18 juin")
          expect(page).to have_css(".fr-tooltip", text: "Amiens 18 juin", visible: :all)
        end
      end

      context "quand le type de parcours est long et contient des guillemets" do
        before do
          ma_campagne.parcours_type.update!(libelle: "Parcours « complet » des compétences")
        end

        it "le type de parcours s'affiche en entier, sans info-bulle" do
          visit admin_campagnes_path

          ligne = find("#campagnes tr", text: "Amiens 18 juin")
          expect(ligne).to have_css("p", text: "Parcours « complet » des compétences")
          expect(ligne).to have_no_css(".fr-tooltip", text: "complet", visible: :all)
        end

        it "aucun guillemet ne passe seul à la ligne" do
          visit admin_campagnes_path

          expect(page.html).to include "Parcours «\u00A0complet\u00A0» des compétences"
        end
      end

      it "tronque le compte sur une ligne et marque l'absence de dernière évaluation" do
        visit admin_campagnes_path

        within(find("#campagnes tr", text: "Amiens 18 juin")) do
          expect(page).to have_css(".tableau-campagnes__compte .texte-tronque",
                                   text: compte_connecte.display_name)
          expect(page).to have_css("td.tableau-campagnes__derniere-evaluation", exact_text: "-")
        end
      end

      it "propose le filtre Structure avant Compte" do
        visit admin_campagnes_path

        boutons = all(".filtres-liste__filtre > button").map(&:text)
        expect(boutons.first(2)).to eq [ I18n.t("admin.campagnes.filtres.structure"),
                                         I18n.t("admin.campagnes.filtres.compte") ]
      end

      it "cumule les filtres, les affiche en tags et retire un filtre au clic" do
        visit admin_campagnes_path(q: { compte_id_eq: campagne.compte_id,
                                        created_at_gteq: "2025-01-01" },
                                   order: "libelle_asc")

        tag_compte = I18n.t("admin.campagnes.filtres.tags.compte",
                            valeur: campagne.compte.display_name)
        tag_depuis = I18n.t("admin.campagnes.filtres.tags.depuis", valeur: "01/01/2025")
        expect(page).to have_content "Rouen 30 mars"
        expect(page).not_to have_content "Amiens 18 juin"
        expect(page).to have_css(".fr-tag", text: tag_compte)
        expect(page).not_to have_css("#search_status_sidebar_section")

        find(".fr-tag", text: tag_compte).click

        expect(page).to have_content "Rouen 30 mars"
        expect(page).not_to have_content "Amiens 18 juin"
        expect(page).not_to have_css(".fr-tag", text: tag_compte)
        expect(page).to have_css(".fr-tag", text: tag_depuis)
        expect(page).to have_current_path(/order=libelle_asc/)
      end

      it "filtre par période à partir d'une seule date, et réinitialise les filtres" do
        visit admin_campagnes_path(q: { created_at_lteq: "2024-12-31" })

        expect(page).to have_content "Amiens 18 juin"
        expect(page).not_to have_content "Rouen 30 mars"

        click_link I18n.t("admin.filtres_liste.reinitialiser")

        expect(page).to have_content "Rouen 30 mars"
        expect(page).not_to have_css(".fr-tag")
      end
    end

    context 'quelque soit le rôle' do
      let!(:evaluation) { create :evaluation, campagne: campagne }
      let!(:evaluation_conseiller) { create :evaluation, campagne: ma_campagne }

      before { visit admin_campagnes_path }

      it "affiche le nombre d'évaluation par campagne" do
        expect(page).to have_css("#campagnes thead th",
                                 text: Campagne.human_attribute_name(:nombre_evaluations))
        within(find("#campagnes tr", text: 'Amiens 18 juin')) do
          expect(page).to have_css("td.tableau-campagnes__nombre", exact_text: '1')
        end
      end
    end
  end

  describe 'création' do
    let!(:situation_inventaire) { create :situation_inventaire }
    let!(:situation_maintenance) { create :situation_maintenance }
    let!(:parcours_type_complet) do
      parcours = create :parcours_type, :complet
      parcours.situations_configurations.create situation: situation_inventaire
      parcours.situations_configurations.create situation: situation_maintenance
      parcours
    end

    context 'en superadmin' do
      before do
        compte_connecte.update(role: 'superadmin')
        visit new_admin_campagne_path
        fill_in :campagne_libelle, with: 'Belfort, pack demandeur'
        fill_in :campagne_code, with: 'CODESUPERADMIN'
      end

      context 'crée la campagne, associé au compte courant' do
        before do
          choose "campagne_type_programme_#{parcours_type_complet.type_de_programme}"
          choose "campagne_parcours_type_id_#{parcours_type_complet.id}"
          click_on 'Créer'
        end

        it do
          campagne = Campagne.order(:created_at).last
          expect(campagne.code).to eq 'CODESUPERADMIN'
          expect(campagne.compte).to eq compte_connecte

          situations_configurations = campagne.situations_configurations.includes(:situation)
          expect(situations_configurations[0].situation).to eq situation_inventaire
          expect(situations_configurations[1].situation).to eq situation_maintenance
        end
      end
    end

    context 'en conseiller' do
      let!(:parcours_type_competences_de_base) do
        parcours = create :parcours_type, nom_technique: :competences_de_base
        parcours.situations_configurations.create situation: situation_maintenance
        parcours
      end
      let!(:situation_plan_de_la_ville) { create :situation_plan_de_la_ville }
      let(:structure_conseiller) { create :structure_locale, code_postal: '45312' }

      before do
        allow(GenerateurAleatoire).to receive(:majuscules).with(3).and_return 'CDI'
        visit new_admin_campagne_path
        fill_in :campagne_libelle, with: 'Belfort, pack demandeur'
      end

      context 'choisir son parcours' do
        before do
          Bullet.enable = false
          choose "campagne_type_programme_#{parcours_type_complet.type_de_programme}"
          choose "campagne_parcours_type_id_#{parcours_type_complet.id}"
          click_on 'Créer'
          Bullet.enable = true
        end

        it do
          campagne = Campagne.order(:created_at).last
          expect(campagne.libelle).to eq 'Belfort, pack demandeur'
          expect(campagne.code).to eq 'CDI45312'
          expect(campagne.compte).to eq compte_connecte
          within('.panel-programme') do
            expect(page).to have_content parcours_type_complet.libelle
          end
        end
      end

      it 'sélectionne des modules de parcours optionnels' do
        Bullet.enable = false
        choose "campagne_type_programme_#{parcours_type_complet.type_de_programme}"
        choose "campagne_parcours_type_id_#{parcours_type_complet.id}"
        check 'campagne_options_personnalisation_plan_de_la_ville'
        click_on 'Créer'
        Bullet.enable = true

        campagne = Campagne.order(:created_at).last
        expect(Campagne.avec_situation(situation_plan_de_la_ville).first).to eq campagne
      end
    end
  end

  describe 'modification' do
    let!(:questionnaire_sans_livraison) { create :questionnaire, :livraison_sans_redaction }
    let!(:questionnaire_avec_livraison) { create :questionnaire, :livraison_avec_redaction }
    let!(:situation_livraison) do
      create :situation_livraison, questionnaire: questionnaire_sans_livraison
    end
    let!(:parcours_type) do
      parcours = create :parcours_type, nom_technique: :parcours_type
      parcours.situations_configurations.create situation: situation_livraison
      parcours
    end
    let!(:campagne) do
      autre_compte_conseiller = create :compte_admin, email: 'orga@eva.fr'
      create :campagne, libelle: 'Rouen 30 mars', code: 'A5ROUEN',
                        compte: autre_compte_conseiller, parcours_type: parcours_type
    end

    context 'en superadmin' do
      before do
        compte_connecte.update(role: 'superadmin')
        visit edit_admin_campagne_path(campagne)
      end

      context 'modifie la campagne et ses situations' do
        before do
          fill_in :campagne_code, with: 'UNC0D3'
          select 'Livraison avec rédaction',
                 from: 'campagne_situations_configurations_attributes_0_questionnaire_id'
          click_on 'Modifier la campagne'
        end

        it do
          campagne = Campagne.order(:created_at).last
          expect(campagne.code).to eq 'UNC0D3'

          situations_configurations = campagne.situations_configurations.includes(:situation)
          expect(situations_configurations[0].situation).to eq situation_livraison
          expect(situations_configurations[0].questionnaire).to eq questionnaire_avec_livraison
        end
      end
    end
  end

  describe "consultation des évaluations d'une campagne" do
    let!(:ma_campagne) { create :campagne, compte: compte_connecte }

    it "affiche le nombre d'évaluations visibles de la campagne" do
      create_list :evaluation, 3, :eva, campagne: ma_campagne
      create(:evaluation, :eva, campagne: ma_campagne).destroy
      create :evaluation, :eva

      visit admin_campagne_path(ma_campagne)

      expect(page).to have_link "Consulter 3 évaluations"
    end

    it "n'affiche pas le nombre total quand certaines évaluations ne sont pas visibles" do
      create_list :evaluation, 3, :eva, campagne: ma_campagne
      create_list :evaluation, 2, :evapro, campagne: ma_campagne

      visit admin_campagne_path(ma_campagne)

      expect(page).not_to have_link "Consulter 5 évaluations"
      expect(page).to have_link "Consulter 3 évaluations"
    end
  end

  describe "consultation des bénéficiaires d'une campagne" do
    let!(:ma_campagne) { create :campagne, compte: compte_connecte }
    let(:alice) { create :beneficiaire, nom: "Alice Martin" }
    let(:bob) { create :beneficiaire, nom: "Bob Durand" }
    let(:chloe) { create :beneficiaire, nom: "Chloé Petit" }

    before do
      create_list :evaluation, 2, :eva, campagne: ma_campagne, beneficiaire: alice
      create :evaluation, :eva, campagne: ma_campagne, beneficiaire: bob
      create(:evaluation, :eva, campagne: ma_campagne, beneficiaire: chloe).destroy
      create :evaluation, :eva, beneficiaire: create(:beneficiaire, nom: "Denis Autre")
    end

    it "affiche le nombre de personnes évaluées et ouvre leur liste" do
      visit admin_campagne_path(ma_campagne)
      click_on "Consulter 2 bénéficiaires", match: :first

      expect(page).to have_content "Alice Martin", count: 1
      expect(page).to have_content "Bob Durand"
      expect(page).not_to have_content "Chloé Petit"
      expect(page).not_to have_content "Denis Autre"
    end

    it "place les liens de consultation en bas du bloc Gestion, après les paramètres" do
      visit admin_campagne_path(ma_campagne)

      lien_sous_parametres = ".action_item--sidebar-parametres ~ .action_item a.fr-link"
      within "#action_items_sidebar_section" do
        expect(page).to have_css(lien_sous_parametres, text: "Consulter 3 évaluations")
        expect(page).to have_css(lien_sous_parametres, text: "Consulter 2 bénéficiaires")
      end
    end

    context "quand la campagne est evapro" do
      let!(:campagne_evapro) do
        create :campagne, :avec_parcours_evapro, compte: compte_connecte
      end

      it "affiche aussi le bouton bénéficiaires" do
        create :evaluation, :evapro, campagne: campagne_evapro
        visit admin_campagne_path(campagne_evapro)

        expect(page).to have_link "Consulter 1 bénéficiaire"
      end
    end
  end

  describe "consultation d'une campagne" do
    it "affiche le nom de la campagne en titre de niveau 1" do
      campagne = create :campagne, compte: compte_connecte

      visit admin_campagne_path(campagne)

      expect(page).to have_css("h1.campagne--titre", text: campagne.display_name)
    end
  end

  describe "autorisation accès privés" do
    let(:mon_collegue) do
      create :compte_conseiller, nom: "Martin",
             structure: compte_connecte.structure
    end
    let!(:ma_campagne) { create :campagne, compte: compte_connecte }

    context "quand la campagne est privée" do
      before do
        ma_campagne.update(privee: true)
        ma_campagne.campagne_compte_autorisations.create!(compte_id: mon_collegue.id)
        visit admin_campagne_path(ma_campagne.reload)
      end

      it "je peux retirer l'autorisation de n'importe quel collègue sans recharger la page",
         :js do
        page.execute_script("window.pageNonRechargee = true")
        espionne_fetch
        within('#acces_prives_sidebar_section') do
          libelle = I18n.t('tag.retirer', contenu: mon_collegue.display_name)
          find("button[aria-label='#{libelle}']").click
        end
        expect(page).not_to have_content(mon_collegue.nom)
        expect(page).to have_css("body[data-statut-fetch='204']")
        expect(page.evaluate_script("window.pageNonRechargee")).to be(true)
        expect(ma_campagne.reload.campagne_compte_autorisations).to be_empty
        expect(CampagneCompteAutorisation.only_deleted).to be_empty
      end

      context "quand mon collègue consulte la campagne" do
        before do
          deconnecte()
          connecte(mon_collegue)
          visit admin_campagne_path(ma_campagne.reload)
        end

        it "il voit qu'il y est autorisé" do
          expect(page).to have_css('#acces_prives_sidebar_section')
          expect(page).to have_css('#acces_prives_sidebar_section p.fr-tag',
                                   text: mon_collegue.display_name)
          expect(page).not_to have_css('#acces_prives_sidebar_section .fr-tag--dismiss')
        end
      end

      context "quand le collègue autorisé n'a qu'un email long" do
        let(:collegue_sans_nom) do
          create :compte_conseiller, prenom: nil, nom: nil,
                                     etape_inscription: :preinscription,
                                     email: "prenom.nomtreslong.duconseiller@structureinsertion.fr",
                                     structure: compte_connecte.structure
        end

        it "affiche le tag sans déborder de la sidebar", :js do
          ma_campagne.campagne_compte_autorisations.create!(compte_id: collegue_sans_nom.id)
          visit admin_campagne_path(ma_campagne)

          depassement = page.evaluate_script(<<~JS)
            (() => {
              const section = document.querySelector('#acces_prives_sidebar_section');
              const panel = section.querySelector('.panel_contents').getBoundingClientRect();
              const tags = [...section.querySelectorAll('.fr-tag')];
              return Math.max(...tags.map(tag => tag.getBoundingClientRect().right - panel.right));
            })()
          JS
          expect(depassement).to be <= 0
        end
      end
    end

    context "quand une autorisation référence un compte supprimé (autorisation orpheline)" do
      before do
        ma_campagne.update(privee: true)
        autorisation = CampagneCompteAutorisation.new(campagne_id: ma_campagne.id,
                                                     compte_id: SecureRandom.uuid)
        autorisation.save!(validate: false)
        visit admin_campagne_path(ma_campagne.reload)
      end

      it "affiche la page sans erreur" do
        expect(page).to have_http_status(200)
      end
    end

    context "quand la campagne n'est pas privée" do
      it "n'affiche pas la sidebar" do
        visit admin_campagne_path(ma_campagne.reload)
        expect(page).not_to have_css('#acces_prives_sidebar_section')
      end
    end
  end

  describe "suppression" do
    let!(:campagne) do
      autre_compte_conseiller = create :compte_admin, email: 'orga@eva.fr'
      create :campagne, libelle: 'Rouen 30 mars', code: 'A5ROUEN', compte: autre_compte_conseiller
    end
    let!(:evaluation) { create :evaluation, campagne: campagne }

    context 'quand je supprime une campagne avec des évaluations associées déjà supprimée' do
      before do
        evaluation.destroy
        campagne.destroy
      end

      it "soft_delete la campagne mais garde l'association avec l'evaluation" do
        expect(campagne.deleted_at).not_to be_nil
        expect(evaluation.campagne_id).to eq campagne.id
      end
    end
  end
end

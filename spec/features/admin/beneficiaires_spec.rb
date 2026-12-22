require 'rails_helper'

describe 'Admin - Bénéficiaires', type: :feature do
  describe 'show' do
    context "quand le conseiller n'a pas accès" do
      let!(:conseiller) { create :compte_conseiller, :structure_avec_admin }
      let!(:autre_conseiller) { create :compte_conseiller, :structure_avec_admin }
      let!(:beneficiaire) { create :beneficiaire }
      let!(:campagne_visible) {
        create :campagne, :avec_parcours_positionnement, compte: conseiller }
      let!(:autre_campagne) {
        create :campagne, :avec_parcours_positionnement, compte: autre_conseiller }
      let!(:evaluation_visible) do
        create(
          :evaluation,
          :eva,
          beneficiaire: beneficiaire,
          campagne: campagne_visible
        )
      end
      let!(:evaluation_non_visible) do
        create(:evaluation, :eva, :positionnement, beneficiaire: beneficiaire,
          campagne: autre_campagne)
      end

      before { connecte(conseiller) }

      it "le conseiller voit uniquement les évaluations auxquelles il a accès" do
        Bullet.enable = false if defined?(Bullet)

        visit admin_beneficiaire_path(beneficiaire)

        expect(page).to have_css("[data-id='#{evaluation_visible.id}']")
        expect(page).not_to have_css("[data-id='#{evaluation_non_visible.id}']")

        Bullet.enable = true if defined?(Bullet)
      end
    end
  end

  describe "index" do
    context "en tant qu'admin" do
      let!(:structure) { create :structure_locale, :avec_admin }
      let!(:compte_admin) { create :compte_admin, structure: structure }

      before do
        connecte(compte_admin)
        visit admin_beneficiaires_path
      end

      it "n'affiche pas le bouton 'Nouveau bénéficiaire'" do
        expect(page).not_to have_content("Nouveau bénéficiaire")
        expect(page).not_to have_link("Nouveau bénéficiaire")
      end
    end

    context "en tant que superadmin" do
      before do
        connecte(create(:compte_superadmin))
        visit admin_beneficiaires_path
      end

      it "affiche le bouton de création à droite du titre, et plus dans la barre latérale" do
        libelle = I18n.t("admin.beneficiaires.titre.nouveau")

        bouton = "#titlebar_right a.fr-btn.fr-btn--primary.fr-btn--sm" \
                 "[href='#{new_admin_beneficiaire_path}']"
        expect(page).to have_css(bouton, text: libelle)
        expect(page).not_to have_css("#sidebar a[href='#{new_admin_beneficiaire_path}']")
      end
    end

    context "colonne Suivi" do
      let!(:compte_admin) { create :compte_admin }
      let(:campagne) { create :campagne, compte: compte_admin }

      before do
        create :evaluation, :eva, campagne: campagne
        connecte(compte_admin)
      end

      it "affiche la colonne Suivi entre le code bénéficiaire et la date de création" do
        visit admin_beneficiaires_path

        entetes = all("thead th").map(&:text)
        position = ->(titre) { entetes.index { _1.start_with?(titre) } }
        expect(position.call("Suivi")).to eq position.call("Code bénéficiaire") + 1
        expect(position.call("Créé le")).to eq position.call("Suivi") + 1
      end
    end

    context "tri par statut de suivi" do
      let!(:compte_admin) { create :compte_admin }
      let(:campagne) { create :campagne, compte: compte_admin }
      let(:attributs_concernee) do
        { campagne: campagne, synthese_competences_de_base: :illettrisme_potentiel,
          completude: "complete" }
      end
      let!(:non_concerne) { create(:evaluation, :eva, campagne: campagne).beneficiaire }
      let!(:a_renseigner) { create(:evaluation, :eva, attributs_concernee).beneficiaire }
      let!(:suite_engagee) do
        create(:evaluation, :eva, :avec_mise_en_action, effectuee: true,
                                                        **attributs_concernee).beneficiaire
      end

      before do
        Bullet.enable = false
        allow(ENV).to receive(:[]).and_call_original
        allow(ENV).to receive(:[]).with("DATE_STATUT_SUIVI").and_return("2020-01-01")
        connecte(compte_admin)
      end

      after { Bullet.enable = true }

      it "trie dans l'ordre des statuts, les non concernés en dernier" do
        visit admin_beneficiaires_path
        click_link "Suivi"

        codes = [ suite_engagee, a_renseigner, non_concerne ].map(&:code_beneficiaire)
        expect(find("tbody").text).to match(/#{codes.join(".*")}/m)
      end

      it "inverse l'ordre au second clic" do
        visit admin_beneficiaires_path
        click_link "Suivi"
        click_link "Suivi"

        codes = [ non_concerne, a_renseigner, suite_engagee ].map(&:code_beneficiaire)
        expect(find("tbody").text).to match(/#{codes.join(".*")}/m)
      end
    end

    context "filtre Suivi" do
      let!(:compte_admin) { create :compte_admin }
      let(:campagne) { create :campagne, compte: compte_admin }
      let(:autre_campagne) { create :campagne, compte: compte_admin }
      let(:attributs_concernee) do
        { synthese_competences_de_base: :illettrisme_potentiel, completude: "complete" }
      end
      let!(:non_concerne) { create(:evaluation, :eva, campagne: campagne).beneficiaire }
      let!(:a_renseigner) do
        create(:evaluation, :eva, campagne: campagne, **attributs_concernee).beneficiaire
      end
      let!(:a_renseigner_autre_campagne) do
        create(:evaluation, :eva, campagne: autre_campagne, **attributs_concernee).beneficiaire
      end

      before do
        Bullet.enable = false
        allow(ENV).to receive(:[]).and_call_original
        allow(ENV).to receive(:[]).with("DATE_STATUT_SUIVI").and_return("2020-01-01")
        connecte(compte_admin)
      end

      after { Bullet.enable = true }

      it "propose les statuts dans le menu Suivi de la barre de filtres" do
        visit admin_beneficiaires_path

        libelles = all("#filtre-suivi label", visible: :all).map { _1.text(:all).strip }
        expect(libelles).to eq %w[a_renseigner reporte suite_engagee pas_de_suite]
          .map { I18n.t("statut_suivi.#{_1}") }
      end

      it "ne garde que les bénéficiaires des statuts choisis" do
        visit admin_beneficiaires_path(q: { statut_suivi_in: [ "a_renseigner" ] })

        expect(page).to have_content(a_renseigner.code_beneficiaire)
        expect(page).not_to have_content(non_concerne.code_beneficiaire)
      end

      it "se combine avec le filtre campagne" do
        visit admin_beneficiaires_path(q: { statut_suivi_in: [ "a_renseigner" ],
                                            evaluations_campagne_id_eq: campagne.id })

        expect(page).to have_content(a_renseigner.code_beneficiaire)
        expect(page).not_to have_content(a_renseigner_autre_campagne.code_beneficiaire)
      end
    end

    describe "onglets au-dessus des filtres" do
      let!(:compte_admin) { create :compte_admin }
      let(:campagne) { create :campagne, compte: compte_admin }
      let(:attributs_suivie) do
        { campagne: campagne, synthese_competences_de_base: :illettrisme_potentiel,
          completude: "complete" }
      end
      let!(:en_difficulte) { create(:evaluation, :eva, attributs_suivie).beneficiaire }
      let!(:sans_difficulte) { create(:evaluation, :eva, campagne: campagne).beneficiaire }
      let(:onglet_tous) { I18n.t("admin.beneficiaires.onglets.tous") }
      let(:onglet_en_difficulte) { I18n.t("admin.beneficiaires.onglets.en_difficulte") }

      before do
        create(:evaluation, :eva, beneficiaire: en_difficulte, **attributs_suivie)
        Bullet.enable = false
        allow(ENV).to receive(:[]).and_call_original
        allow(ENV).to receive(:[]).with("DATE_STATUT_SUIVI").and_return("2020-01-01")
        connecte(compte_admin)
      end

      after { Bullet.enable = true }

      it "ouvre Tous les bénéficiaires au-dessus des filtres, avec un compteur par onglet" do
        visit admin_beneficiaires_path

        expect(page).to have_css("[data-filtres-liste-zone=onglets] + #beneficiaires-filtres")
        expect(page).to have_css("a[aria-current='page']", text: onglet_tous)
        expect(page).to have_css(".onglets-liste a[data-filtres-liste-lien]", count: 2)
        expect(page).to have_css(".onglets-liste a", text: /#{onglet_tous}.*2/m)
        expect(page).to have_css(".onglets-liste a", text: /#{onglet_en_difficulte}.*1/m)
      end

      it "change d'onglet en gardant filtres et tri, en page 1 et sans sélection" do
        visit admin_beneficiaires_path(order: "nom_asc", page: 2,
                                       selection: [ sans_difficulte.id ],
                                       q: { evaluations_campagne_id_eq: campagne.id })
        click_link onglet_en_difficulte

        expect(page).to have_css("tbody tr", text: en_difficulte.code_beneficiaire, count: 1)
        expect(page).to have_no_content(sans_difficulte.code_beneficiaire)
        expect(page).to have_current_path(/scope=en_difficulte/)
        expect(page).to have_current_path(/order=nom_asc/)
        expect(page).to have_current_path(/campagne_id_eq%5D=#{campagne.id}/)
        expect(page).to have_no_current_path(/page=|selection/)
      end

      it "garde l'onglet pendant une recherche, dont les compteurs suivent le résultat" do
        visit admin_beneficiaires_path(scope: :en_difficulte)
        fill_in I18n.t("admin.beneficiaires.filtres.rechercher"),
                with: sans_difficulte.code_beneficiaire
        click_button I18n.t("admin.beneficiaires.filtres.lancer_recherche")

        expect(page).to have_css("a[aria-current='page']", text: onglet_en_difficulte)
        expect(page).to have_css(".onglets-liste a", text: /#{onglet_tous}.*1/m)
        expect(page).to have_css(".onglets-liste a", text: /#{onglet_en_difficulte}.*0/m)
      end
    end
  end

  describe "barre de filtres" do
    let!(:compte_admin) { create :compte_admin }
    let(:campagne) { create :campagne, compte: compte_admin, libelle: "Parcours complet" }
    let!(:laure) { create(:evaluation, :eva, campagne: campagne).beneficiaire }
    let!(:andre) { create(:evaluation, :eva, campagne: campagne).beneficiaire }
    let(:compte_connecte) { compte_admin }

    before do
      laure.update!(nom: "Laure Humbert", created_at: Date.new(2025, 3, 1))
      andre.update!(nom: "André Lebreton", created_at: Date.new(2024, 3, 1))
      Bullet.enable = false
      connecte(compte_connecte)
    end

    after { Bullet.enable = true }

    it "remplace le panneau de recherche à droite de la liste" do
      visit admin_beneficiaires_path

      expect(page).not_to have_css("#filters_sidebar_section")
      expect(page).to have_css(
        "#beneficiaires-filtres + [data-filtres-liste-zone=resultats] > #beneficiaires-selection"
      )
      %w[campagne suivi periode].each do |filtre|
        expect(page).to have_css("button.fr-btn--tertiary",
                                 text: I18n.t("admin.beneficiaires.filtres.#{filtre}"))
      end
    end

    it "filtre par nom de bénéficiaire" do
      visit admin_beneficiaires_path
      fill_in I18n.t("admin.beneficiaires.filtres.rechercher"), with: "laure"
      click_button I18n.t("admin.beneficiaires.filtres.lancer_recherche")

      expect(page).to have_content(laure.code_beneficiaire)
      expect(page).not_to have_content(andre.code_beneficiaire)
    end

    it "filtre par code bénéficiaire" do
      visit admin_beneficiaires_path
      fill_in I18n.t("admin.beneficiaires.filtres.rechercher"),
              with: andre.code_beneficiaire.downcase
      click_button I18n.t("admin.beneficiaires.filtres.lancer_recherche")

      expect(page).to have_content(andre.code_beneficiaire)
      expect(page).not_to have_content(laure.code_beneficiaire)
    end

    it "rappelle la saisie quand la recherche ne trouve aucun bénéficiaire" do
      visit admin_beneficiaires_path
      fill_in I18n.t("admin.beneficiaires.filtres.rechercher"), with: "introuvable"
      click_button I18n.t("admin.beneficiaires.filtres.lancer_recherche")

      expect(page).to have_content I18n.t("admin.filtres_liste.aucun_resultat.recherche",
                                          recherche: "introuvable")
    end

    it "ne propose pas le filtre Structure à un admin de structure" do
      visit admin_beneficiaires_path

      expect(page).not_to have_button(I18n.t("admin.beneficiaires.filtres.structure"))
    end

    context "en tant que superadmin" do
      let(:compte_connecte) { create :compte_superadmin }

      it "propose le filtre Structure avant Campagne, et l'affiche en tag" do
        structure = compte_admin.structure
        q = { evaluations_campagne_compte_structure_id_eq: structure.id }
        visit admin_beneficiaires_path(q: q)

        boutons = all(".filtres-liste__filtre > button").map(&:text)
        expect(boutons.first(2)).to eq [ I18n.t("admin.beneficiaires.filtres.structure"),
                                         I18n.t("admin.beneficiaires.filtres.campagne") ]
        tag = I18n.t("admin.beneficiaires.filtres.tags.structure", valeur: structure.nom)
        expect(page).to have_css(".fr-tag", text: tag)
      end
    end

    it "filtre par période de création à partir d'une seule date" do
      visit admin_beneficiaires_path(q: { created_at_gteq: "2025-01-01" })

      expect(page).to have_content(laure.code_beneficiaire)
      expect(page).not_to have_content(andre.code_beneficiaire)
      expect(find_field(I18n.t("admin.date_depuis")).value).to eq "2025-01-01"
    end

    it "affiche les filtres appliqués en tags et retire le filtre au clic sur le tag" do
      visit admin_beneficiaires_path(q: { evaluations_campagne_id_eq: campagne.id,
                                          created_at_gteq: "2025-01-01" },
                                     order: "nom_asc")

      tag_campagne = I18n.t("admin.beneficiaires.filtres.tags.campagne",
                            valeur: "Parcours complet")
      tag_depuis = I18n.t("admin.beneficiaires.filtres.tags.depuis", valeur: "01/01/2025")
      expect(page).to have_css(".fr-tag", text: tag_campagne)
      expect(page).to have_css(".fr-tag", text: tag_depuis)
      expect(page).not_to have_css("#search_status_sidebar_section")

      find(".fr-tag", text: tag_depuis).click

      expect(page).to have_content(andre.code_beneficiaire)
      expect(page).to have_css(".fr-tag", text: tag_campagne)
      expect(page).not_to have_css(".fr-tag", text: tag_depuis)
      expect(page).to have_current_path(/order=nom_asc/)
    end

    it "réinitialise tous les filtres" do
      visit admin_beneficiaires_path(q: { nom_ou_code_contient: "laure" }, order: "nom_asc")

      click_link I18n.t("admin.filtres_liste.reinitialiser")

      expect(page).not_to have_css("[data-filtres-liste-zone=actifs] .fr-tag")
      expect(page).to have_content(andre.code_beneficiaire)
      expect(page).to have_current_path(/order=nom_asc/)
    end

    it "n'affiche pas de lien de réinitialisation sans filtre" do
      visit admin_beneficiaires_path

      expect(page).not_to have_link(I18n.t("admin.filtres_liste.reinitialiser"))
    end
  end

  describe "suivi groupé", :js do
    let!(:compte_admin) { create :compte_admin }
    let(:campagne) { create :campagne, compte: compte_admin }
    let(:attributs_concernee) do
      { campagne: campagne, synthese_competences_de_base: :illettrisme_potentiel,
        completude: "complete" }
    end
    let!(:premier) { create(:evaluation, :eva, attributs_concernee).beneficiaire }
    let!(:second) { create(:evaluation, :eva, attributs_concernee).beneficiaire }
    let!(:non_coche) { create(:evaluation, :eva, attributs_concernee).beneficiaire }

    before do
      Bullet.enable = false
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with("DATE_STATUT_SUIVI").and_return("2020-01-01")
      connecte(compte_admin)
      # En mode JS, la connexion n'est pas terminée au retour de connecte
      page.assert_current_path(admin_dashboard_path)
    end

    after { Bullet.enable = true }

    def coche(beneficiaire)
      find("tr", text: beneficiaire.code_beneficiaire).find("label").click
    end

    it "renvoie sur tous les bénéficiaires, à jour et sans sélection" do
      visit admin_beneficiaires_path(q: { statut_suivi_in: [ "a_renseigner" ] })
      [ premier, second ].each { |beneficiaire| coche(beneficiaire) }
      expect(page).to have_content(I18n.t("components.tableau.lignes_selectionnees", count: 2))
      click_button I18n.t("admin.beneficiaires.actions_groupees.renseigner_suivi")
      click_button I18n.t("admin.beneficiaires.modal_suivi_groupe.oui")
      click_on I18n.t(
        "activerecord.attributes.mise_en_action.remediation.formation_competences_de_base"
      )
      click_button I18n.t("admin.beneficiaires.modal_suivi_groupe.enregistrer")

      expect(page).to have_content(
        I18n.t("admin.beneficiaires.renseigner_suivi_groupe.success.titre", count: 2)
      )
      expect(page).to have_content(non_coche.code_beneficiaire)
      expect(page).to have_unchecked_field("beneficiaire_ids[]", with: non_coche.id,
                                                                 visible: :all)
      [ premier, second ].each do |beneficiaire|
        ligne = find("tr", text: beneficiaire.code_beneficiaire)
        expect(ligne).to have_content(I18n.t("statut_suivi.suite_engagee"))
        expect(ligne).to have_unchecked_field("beneficiaire_ids[]", with: beneficiaire.id,
                                                                    visible: :all)
      end
      expect(page).to have_button(I18n.t("admin.beneficiaires.actions_groupees.renseigner_suivi"),
                                  disabled: true)
    end

    it "conserve la sélection en changeant de page et l'affiche en tête du tableau" do
      allow(ActiveAdmin.application.namespace(:admin).resource_for(Beneficiaire))
        .to receive(:per_page).and_return(1)
      visit admin_beneficiaires_path
      coche(non_coche)
      within(".fr-pagination") { click_link "2" }

      expect(page).to have_content(I18n.t("components.tableau.lignes_selectionnees", count: 1))
      expect(page).to have_css("tbody tr:first-child", text: non_coche.code_beneficiaire)
      expect(find("tbody tr:first-child")).to have_content(I18n.t("statut_suivi.a_renseigner"))
      expect(find("tbody tr:first-child")).not_to have_content(I18n.t("statut_suivi.suite_engagee"))
      expect(page).to have_css("tbody tr:nth-child(2)", text: second.code_beneficiaire)
      expect(page).to have_checked_field("beneficiaire_ids[]", with: non_coche.id, visible: :all)
    end

    it "fusionne les bénéficiaires sélectionnés dans le plus ancien" do
      visit admin_beneficiaires_path
      expect(page).to have_button(I18n.t("admin.beneficiaires.actions_groupees.fusionner"),
                                  disabled: true)
      [ premier, second ].each { |beneficiaire| coche(beneficiaire) }
      click_button I18n.t("admin.beneficiaires.actions_groupees.fusionner")
      within("#fr-modal-fusionner") do
        expect(page).to have_css("li", count: 2)
        click_button I18n.t("admin.beneficiaires.modal_fusion.confirmer")
      end

      expect(page).to have_current_path(admin_beneficiaire_path(premier))
      expect(page).to have_content(
        I18n.t("admin.beneficiaires.fusion.success.notice", beneficiaire_nom: premier.nom)
      )
    end
  end
end

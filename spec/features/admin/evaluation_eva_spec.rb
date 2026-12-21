require 'rails_helper'
require 'pdf/reader'

describe 'Admin - Evaluation eva', type: :feature do
  before { Bullet.enable = false }

  after { Bullet.enable = true }

  let(:role) { 'admin' }
  let(:mon_compte) { create :compte, role: role }
  let(:parcours_type) { create :parcours_type, :competences_de_base }
  let(:ma_campagne) do
    create :campagne, compte: mon_compte, libelle: 'Paris 2019', code: 'PARIS2019',
                      parcours_type: parcours_type
  end

  describe '#index' do
    before { connecte(mon_compte) }

    context "évaluation potentiellement en situation d'illettrisme" do
      let!(:evaluation_illettrisme) do
        create(:evaluation, :eva, campagne: ma_campagne,
                                  synthese_competences_de_base: :illettrisme_potentiel)
      end

      it "affiche la pastille hors du scope illettrisme_potentiel" do
        visit admin_evaluations_eva_path

        within("tr",
               text: evaluation_illettrisme.beneficiaire.code_beneficiaire) do
          expect(page).to have_css(".ellipse--alerte", visible: :all)
        end
      end

      it "explique la pastille par les difficultés en compétences de base" do
        visit admin_evaluations_eva_path

        within("tr", text: evaluation_illettrisme.beneficiaire.code_beneficiaire) do
          texte = I18n.t("components.pastille.difficultes_competences_de_base")
          expect(page).to have_css(".fr-tooltip", text: texte, visible: :all)
        end
      end

      it "garde la pastille dans le scope illettrisme_potentiel" do
        visit admin_evaluations_eva_path(scope: :illettrisme_potentiel)

        within("tr",
               text: evaluation_illettrisme.beneficiaire.code_beneficiaire) do
          expect(page).to have_css(".ellipse--alerte", visible: :all)
        end
      end
    end

    describe "onglets" do
      let(:onglet_tous) { I18n.t("admin.evaluations_eva.onglets.tous") }
      let(:onglet_difficulte) { I18n.t("admin.evaluations_eva.onglets.illettrisme_potentiel") }
      let!(:en_difficulte) do
        create :evaluation, :eva, campagne: ma_campagne,
                                  synthese_competences_de_base: :illettrisme_potentiel
      end
      let!(:sans_difficulte) { create :evaluation, :eva, campagne: ma_campagne }

      def onglet(libelle)
        find("a[role='tab']", text: libelle)
      end

      def nombre(libelle)
        onglet(libelle).find(".fr-tag").text
      end

      it "ouvre « Tous les bénéficiaires » par défaut sur toutes les évaluations" do
        visit admin_evaluations_eva_path

        expect(onglet(onglet_tous)["aria-selected"]).to eq "true"
        expect(onglet(onglet_difficulte)["aria-selected"]).to eq "false"
        expect(page).to have_content(en_difficulte.beneficiaire.code_beneficiaire)
        expect(page).to have_content(sans_difficulte.beneficiaire.code_beneficiaire)
      end

      it "ne garde dans « Bénéficiaires en difficulté » que l'illettrisme potentiel" do
        visit admin_evaluations_eva_path
        onglet(onglet_difficulte).click

        expect(onglet(onglet_difficulte)["aria-selected"]).to eq "true"
        expect(page).to have_current_path(/scope=illettrisme_potentiel/)
        expect(page).to have_content(en_difficulte.beneficiaire.code_beneficiaire)
        expect(page).not_to have_content(sans_difficulte.beneficiaire.code_beneficiaire)
        expect(page).to have_css(".fr-table__detail",
                                 text: I18n.t("admin.evaluations_eva.tableau.nombre_evaluations",
                                              count: 1))
      end

      it "compte les évaluations de chaque onglet selon la recherche et les filtres" do
        create :evaluation, :eva, synthese_competences_de_base: :illettrisme_potentiel,
                                  campagne: create(:campagne, compte: mon_compte)

        visit admin_evaluations_eva_path(q: { campagne_id_eq: ma_campagne.id })

        expect(nombre(onglet_tous)).to eq "2"
        expect(nombre(onglet_difficulte)).to eq "1"
      end

      it "affiche un compteur à 0 quand l'onglet est vide" do
        visit admin_evaluations_eva_path(q: { beneficiaire_nom_ou_code_contient: "introuvable" })

        expect(nombre(onglet_tous)).to eq "0"
        expect(nombre(onglet_difficulte)).to eq "0"
      end

      it "garde la recherche, les filtres et le tri en changeant d'onglet, et revient en page 1" do
        visit admin_evaluations_eva_path(q: { campagne_id_eq: ma_campagne.id },
                                         order: "debutee_le_asc", page: 2)

        lien = onglet(onglet_difficulte)[:href]
        expect(lien).to include("order=debutee_le_asc")
        expect(lien).to include(CGI.escape("q[campagne_id_eq]") + "=#{ma_campagne.id}")
        expect(lien).to include("scope=illettrisme_potentiel")
        expect(lien).not_to include("page=")
      end

      it "garde l'onglet courant pour la recherche suivante" do
        visit admin_evaluations_eva_path(scope: :illettrisme_potentiel)

        expect(page).to have_field("scope", type: :hidden, with: "illettrisme_potentiel")
      end

      it "garde l'onglet courant en réinitialisant les filtres" do
        visit admin_evaluations_eva_path(scope: :illettrisme_potentiel,
                                         q: { campagne_id_eq: ma_campagne.id })

        click_link I18n.t("admin.filtres_liste.reinitialiser")

        expect(page).to have_current_path(/scope=illettrisme_potentiel/)
        expect(onglet(onglet_difficulte)["aria-selected"]).to eq "true"
      end

      it "exporte les évaluations de l'onglet courant" do
        visit admin_evaluations_eva_path(scope: :illettrisme_potentiel)

        within ".fr-table__footer--end" do
          expect(page).to have_link(I18n.t("active_admin.action_items.telechargement_xls.libelle"),
                                    href: /\.xls\?.*scope=illettrisme_potentiel/)
        end
      end

      it "indique que l'onglet est vide quand aucune évaluation n'y figure" do
        en_difficulte.destroy
        visit admin_evaluations_eva_path(scope: :illettrisme_potentiel)

        expect(page).to have_content I18n.t("admin.evaluations_eva.tableau.aucune_evaluation")
      end

      it "rappelle la recherche quand elle ne trouve rien dans l'onglet" do
        visit admin_evaluations_eva_path(scope: :illettrisme_potentiel,
                                         q: { beneficiaire_nom_ou_code_contient: "introuvable" })

        expect(page).to have_content I18n.t("admin.filtres_liste.aucun_resultat.recherche",
                                            recherche: "introuvable")
      end
    end

    context "colonne Suivi" do
      let!(:evaluation) { create :evaluation, :eva, campagne: ma_campagne }

      it "affiche la colonne Suivi entre la campagne et la date" do
        visit admin_evaluations_eva_path

        trier = ->(colonne) { "#{colonne} #{I18n.t('components.tableau.trier', colonne: colonne)}" }
        expect(all("thead th").map(&:text))
          .to eq [ "Bénéficiaire", "Campagne", trier.call("Suivi"), trier.call("Date"), "" ]
      end

      context "tri par statut de suivi" do
        let(:attributs_concernee) do
          { campagne: ma_campagne, synthese_competences_de_base: :illettrisme_potentiel,
            completude: "complete" }
        end
        let!(:a_renseigner) { create :evaluation, :eva, attributs_concernee }
        let!(:suite_engagee) do
          create :evaluation, :eva, :avec_mise_en_action, effectuee: true, **attributs_concernee
        end

        before do
          allow(ENV).to receive(:[]).and_call_original
          allow(ENV).to receive(:[]).with("DATE_STATUT_SUIVI").and_return("2020-01-01")
        end

        it "trie dans l'ordre des statuts, les non concernées en dernier" do
          visit admin_evaluations_eva_path
          click_link "Suivi"

          noms = [ suite_engagee, a_renseigner, evaluation ].map { |e| e.beneficiaire.nom }
          expect(find("tbody").text).to match(/#{noms.join(".*")}/m)
        end

        it "inverse l'ordre au second clic" do
          visit admin_evaluations_eva_path
          click_link "Suivi"
          click_link "Suivi"

          noms = [ evaluation, a_renseigner, suite_engagee ].map { |e| e.beneficiaire.nom }
          expect(find("tbody").text).to match(/#{noms.join(".*")}/m)
        end
      end
    end

    context "filtre Suivi" do
      let(:autre_campagne) do
        create :campagne, compte: mon_compte, libelle: "Lyon 2020", code: "LYON2020",
                          parcours_type: parcours_type
      end
      let(:attributs_concernee) do
        { synthese_competences_de_base: :illettrisme_potentiel, completude: "complete" }
      end
      let!(:a_renseigner) do
        create :evaluation, :eva, campagne: ma_campagne, **attributs_concernee
      end
      let!(:a_renseigner_autre_campagne) do
        create :evaluation, :eva, campagne: autre_campagne, **attributs_concernee
      end
      let!(:suite_engagee) do
        create :evaluation, :eva, :avec_mise_en_action, effectuee: true,
                                                        campagne: ma_campagne,
                                                        **attributs_concernee
      end
      let!(:non_concernee) { create :evaluation, :eva, campagne: ma_campagne }

      before do
        allow(ENV).to receive(:[]).and_call_original
        allow(ENV).to receive(:[]).with("DATE_STATUT_SUIVI").and_return("2020-01-01")
      end

      it "propose les statuts dans le menu Suivi de la barre de filtres" do
        visit admin_evaluations_eva_path

        libelles = all("#filtre-suivi label", visible: :all).map { _1.text(:all).strip }
        expect(libelles).to eq [ "À renseigner", "Reporté", "Suite engagée", "Pas de suite" ]
      end

      it "ne garde que les évaluations des statuts choisis" do
        visit admin_evaluations_eva_path(q: { statut_suivi_in: %w[a_renseigner suite_engagee] })

        expect(page).to have_content(a_renseigner.beneficiaire.code_beneficiaire)
        expect(page).to have_content(suite_engagee.beneficiaire.code_beneficiaire)
        expect(page).not_to have_content(non_concernee.beneficiaire.code_beneficiaire)
      end

      it "se combine avec le filtre campagne" do
        visit admin_evaluations_eva_path(q: { statut_suivi_in: [ "a_renseigner" ],
                                              campagne_id_eq: ma_campagne.id })

        expect(page).to have_content(a_renseigner.beneficiaire.code_beneficiaire)
        expect(page).not_to have_content(a_renseigner_autre_campagne.beneficiaire.code_beneficiaire)
        expect(page).not_to have_content(suite_engagee.beneficiaire.code_beneficiaire)
      end

      it "se combine avec l'onglet Bénéficiaires en difficulté" do
        visit admin_evaluations_eva_path(scope: :illettrisme_potentiel,
                                         q: { statut_suivi_in: [ "suite_engagee" ] })

        expect(page).to have_content(suite_engagee.beneficiaire.code_beneficiaire)
        expect(page).not_to have_content(a_renseigner.beneficiaire.code_beneficiaire)
      end
    end

    describe "barre de filtres" do
      let(:responsable) { create :compte, structure: mon_compte.structure, prenom: "Andrée" }
      let!(:laure) do
        create :evaluation, :eva, campagne: ma_campagne, created_at: Date.new(2025, 3, 1),
                                  debutee_le: Date.new(2025, 3, 1)
      end
      let!(:andre) do
        create :evaluation, :eva, campagne: ma_campagne, created_at: Date.new(2024, 3, 1),
                                  debutee_le: Date.new(2024, 3, 1),
                                  responsable_suivi: responsable
      end

      before do
        laure.beneficiaire.update!(nom: "Laure Humbert")
        andre.beneficiaire.update!(nom: "André Lebreton")
      end

      def tag(type, valeur)
        I18n.t("admin.evaluations_eva.filtres.tags.#{type}", valeur: valeur)
      end

      it "remplace les colonnes Recherche et Gestion à droite de la liste" do
        visit admin_evaluations_eva_path

        expect(page).not_to have_css("#filters_sidebar_section")
        expect(page).not_to have_css("#action_items_sidebar_section")
        expect(page).not_to have_css(".scopes")
        %w[campagne periode responsable suivi].each do |filtre|
          expect(page).to have_css("button.fr-btn--tertiary",
                                   text: I18n.t("admin.evaluations_eva.filtres.#{filtre}"))
        end
      end

      it "rappelle la saisie et les filtres quand aucune évaluation ne correspond" do
        visit admin_evaluations_eva_path(q: { beneficiaire_nom_ou_code_contient: "introuvable",
                                              statut_suivi_in: [ "reporte" ] })

        expect(page).to have_content I18n.t(
          "admin.filtres_liste.aucun_resultat.recherche_et_filtres", recherche: "introuvable"
        )
      end

      it "filtre par nom de bénéficiaire" do
        visit admin_evaluations_eva_path
        fill_in I18n.t("admin.evaluations_eva.filtres.rechercher"), with: "laure"
        click_button I18n.t("admin.evaluations_eva.filtres.lancer_recherche")

        expect(page).to have_content(laure.beneficiaire.code_beneficiaire)
        expect(page).not_to have_content(andre.beneficiaire.code_beneficiaire)
      end

      it "filtre par période de début à partir d'une seule date" do
        visit admin_evaluations_eva_path(q: { debutee_le_gteq: "2025-01-01" })

        expect(page).to have_content(laure.beneficiaire.code_beneficiaire)
        expect(page).not_to have_content(andre.beneficiaire.code_beneficiaire)
      end

      it "filtre par responsable de suivi et l'affiche en tag" do
        visit admin_evaluations_eva_path(q: { responsable_suivi_id_eq: responsable.id })

        expect(page).to have_content(andre.beneficiaire.code_beneficiaire)
        expect(page).not_to have_content(laure.beneficiaire.code_beneficiaire)
        expect(page).to have_css(".fr-tag", text: tag(:responsable, responsable.display_name))
      end

      it "retire un filtre au clic sur son tag en gardant le tri et l'onglet" do
        visit admin_evaluations_eva_path(q: { campagne_id_eq: ma_campagne.id,
                                              debutee_le_gteq: "2025-01-01" },
                                         order: "debutee_le_asc", scope: "illettrisme_potentiel")

        find(".fr-tag", text: tag(:depuis, "01/01/2025")).click

        expect(page).to have_css(".fr-tag", text: tag(:campagne, ma_campagne.libelle))
        expect(page).not_to have_css(".fr-tag", text: tag(:depuis, "01/01/2025"))
        expect(page).to have_current_path(/order=debutee_le_asc/)
        expect(page).to have_current_path(/scope=illettrisme_potentiel/)
      end

      it "réinitialise tous les filtres" do
        visit admin_evaluations_eva_path(q: { beneficiaire_nom_ou_code_contient: "laure" })

        click_link I18n.t("admin.filtres_liste.reinitialiser")

        expect(page).not_to have_css(".filtres-liste__actifs")
        expect(page).to have_content(andre.beneficiaire.code_beneficiaire)
      end

      it "exporte la liste filtrée depuis le pied du tableau" do
        visit admin_evaluations_eva_path(q: { campagne_id_eq: ma_campagne.id })

        within ".fr-table__footer--end" do
          expect(page).to have_link(I18n.t("active_admin.action_items.telechargement_xls.libelle"),
                                    href: /\.xls\?.*campagne_id_eq/)
        end
      end
    end
  end

  describe '#show' do
    before { connecte(mon_compte) }

    describe "export PDF" do
      let(:evaluation_eva) { create(:evaluation, :eva, campagne: ma_campagne) }

      it "ouvre la modale d'attente au lieu de suivre le lien", :js do
        visit admin_evaluation_eva_path(evaluation_eva)

        click_link I18n.t("admin.evaluations_eva.action_items.exporter")

        expect(page).to have_css("#modal-generation-pdf.fr-modal--opened")
        expect(page).to have_current_path(admin_evaluation_eva_path(evaluation_eva))
      end
    end

    context "avec un responsable de suivi" do
      let(:evaluation_eva) do
        create(:evaluation, :eva, campagne: ma_campagne, responsable_suivi: mon_compte)
      end

      let(:libelle_retirer) { I18n.t('tag.retirer', contenu: mon_compte.display_name) }
      let(:action_choisir) do
        I18n.t('components.recherche_compte.responsable_suivi.action')
      end

      it "masque la recherche d'un responsable tant qu'il y en a un", :js do
        visit admin_evaluation_eva_path(evaluation_eva)

        within("#accompagnement_sidebar_section") do
          expect(page).to have_css("button[aria-label='#{libelle_retirer}']")
          expect(page).to have_no_button(action_choisir)
        end
      end

      it "retire le responsable de suivi sans recharger la page", :js do
        visit admin_evaluation_eva_path(evaluation_eva)
        page.execute_script("window.pageNonRechargee = true")
        espionne_fetch

        within("#accompagnement_sidebar_section") do
          find("button[aria-label='#{libelle_retirer}']").click

          expect(page).to have_no_css(".fr-tag")
          expect(page).to have_button(action_choisir)
        end
        expect(page).to have_css("body[data-statut-fetch='204']")
        expect(page.evaluate_script("window.pageNonRechargee")).to be(true)
        expect(evaluation_eva.reload.responsable_suivi).to be_nil
      end

      it "réaffiche le tag avec un message si la suppression échoue", :js do
        visit admin_evaluation_eva_path(evaluation_eva)
        page.execute_script(
          "window.fetch = () => Promise.resolve(new Response(null, { status: 500 }))"
        )

        within("#accompagnement_sidebar_section") do
          find("button[aria-label='#{libelle_retirer}']").click

          expect(page).to have_content(I18n.t('tag.erreur_suppression'))
          expect(page).to have_css("button[aria-label='#{libelle_retirer}']")
          expect(page).to have_no_button(action_choisir)
        end
        expect(evaluation_eva.reload.responsable_suivi).to eq(mon_compte)
      end

      it "réaffiche le tag à chaque nouvel échec de la suppression", :js do
        visit admin_evaluation_eva_path(evaluation_eva)
        page.execute_script(
          "window.fetch = () => Promise.resolve(new Response(null, { status: 500 }))"
        )

        within("#accompagnement_sidebar_section") do
          find("button[aria-label='#{libelle_retirer}']").click
          expect(page).to have_content(I18n.t('tag.erreur_suppression'))

          find("button[aria-label='#{libelle_retirer}']").click

          expect(page).to have_css("button[aria-label='#{libelle_retirer}']")
          expect(page).to have_content(I18n.t('tag.erreur_suppression'), count: 1)
        end
      end
    end

    context "bloc accompagnement" do
      let(:evaluation_eva) { create(:evaluation, :eva, campagne: ma_campagne) }

      it "enregistre un commentaire" do
        visit admin_evaluation_eva_path(evaluation_eva)

        within("#accompagnement_sidebar_section") do
          expect(page).to have_content(I18n.t("active_admin.sidebars.accompagnement"))
          fill_in I18n.t("admin.evaluations_eva.commentaire.libelle"),
                  with: "Orienté vers une formation"
          click_button I18n.t("admin.evaluations_eva.commentaire.enregistrer")
        end

        expect(evaluation_eva.reload.commentaire).to eq("Orienté vers une formation")
        within("#accompagnement_sidebar_section") do
          expect(page).to have_field(I18n.t("admin.evaluations_eva.commentaire.libelle"),
                                     with: "Orienté vers une formation")
        end
      end

      context "pour un compte qui ne peut que consulter" do
        let(:mon_compte) { create :compte_charge_mission_regionale, :structure_avec_admin }
        let(:evaluation_eva) do
          create(:evaluation, :eva, campagne: create(:campagne), commentaire: "Suivi CIP")
        end

        it "affiche le commentaire sans pouvoir le modifier" do
          visit admin_evaluation_eva_path(evaluation_eva)

          within("#accompagnement_sidebar_section") do
            expect(page).to have_content("Suivi CIP")
            expect(page).to have_no_field(I18n.t("admin.evaluations_eva.commentaire.libelle"))
          end
        end

        it "indique qu'aucun responsable de suivi n'est sélectionné" do
          visit admin_evaluation_eva_path(evaluation_eva)

          within("#accompagnement_sidebar_section") do
            expect(page).to have_content(I18n.t("admin.evaluations_eva.aucun_responsable_suivi"))
          end
        end

        context "sans responsable de suivi ni commentaire" do
          let(:evaluation_eva) { create(:evaluation, :eva, campagne: create(:campagne)) }

          it "affiche le bloc en indiquant qu'il n'y a pas de commentaire" do
            visit admin_evaluation_eva_path(evaluation_eva)

            within("#accompagnement_sidebar_section") do
              expect(page).to have_content(I18n.t("admin.evaluations_eva.aucun_responsable_suivi"))
              expect(page).to have_content(I18n.t("admin.evaluations_eva.commentaire.aucun"))
            end
          end
        end
      end

      it "ne l'indique pas à qui peut choisir un responsable de suivi" do
        visit admin_evaluation_eva_path(evaluation_eva)

        within("#accompagnement_sidebar_section") do
          expect(page).to have_no_content(I18n.t("admin.evaluations_eva.aucun_responsable_suivi"))
        end
      end
    end

    context "branche d'affichage Eva" do
      let(:evaluation_eva) { create(:evaluation, :eva, campagne: ma_campagne) }

      it "affiche une évaluation eva" do
        visit admin_evaluation_eva_path(evaluation_eva)

        expect(page).to have_css(".evaluation__restitution-globale")
      end

      it "affiche le fil d'Ariane de l'évaluation à la place du titre ActiveAdmin" do
        visit admin_evaluation_eva_path(evaluation_eva)

        expect(page).to have_no_css("#page_title")
        expect(page).to have_css("#title_bar > .fr-breadcrumb")
        expect(page).to have_no_css("#main_content .fr-breadcrumb")
        expect(page).to have_link(I18n.t("active_admin.fil_ariane.accueil"), href: admin_root_path,
                                                                    class: "fr-breadcrumb__link")
        expect(page).to have_link(EvaluationEva.model_name.human(count: 2),
                                  href: admin_evaluations_eva_path,
                                  class: "fr-breadcrumb__link")
        expect(page).to have_css(".fr-breadcrumb__link[aria-current]",
                                 text: evaluation_eva.beneficiaire.nom)
      end

      it "affiche les détails de l'évaluation en tête de la colonne de droite" do
        visit admin_evaluation_eva_path(evaluation_eva)

        expect(page).to have_css(
          ".sidebar_section:first-child #evaluation__details",
          text: evaluation_eva.beneficiaire.code_beneficiaire
        )
        expect(page).to have_css(
          "#details_evaluation_sidebar_section + #action_items_sidebar_section"
        )
      end

      it "garde le nom comme seul titre de la colonne principale" do
        visit admin_evaluation_eva_path(evaluation_eva)

        expect(page).to have_css("#main_content h1", count: 1,
                                                     text: evaluation_eva.beneficiaire.nom)
        titre = I18n.t("admin.evaluations_eva.details_evaluation.titre_menu_lateral")
        expect(page).to have_no_css("#main_content h2", text: titre)
      end

      context "quand l'évaluation est incomplète" do
        let(:evaluation_eva) do
          create(:evaluation, :eva, campagne: ma_campagne, completude: "incomplete")
        end

        it "avertit sous le nom, dans la colonne principale" do
          visit admin_evaluation_eva_path(evaluation_eva)

          expect(page).to have_css(
            "#main_content .details-evaluation .fr-alert.fr-alert--warning .fr-alert__title",
            text: I18n.t("admin.evaluations_eva.details_evaluation.incompletude.incomplete.titre")
          )
        end
      end

      context "quand l'évaluation est complète" do
        let(:evaluation_eva) do
          create(:evaluation, :eva, campagne: ma_campagne, completude: "complete")
        end

        it "n'affiche aucune alerte" do
          allow(Restitution::Eva::Completude).to receive(:new)
            .and_return(instance_double(Restitution::Eva::Completude, calcule: "complete"))
          visit admin_evaluation_eva_path(evaluation_eva)

          expect(page).to have_no_css(".details-evaluation .fr-alert")
        end
      end

      it "affiche le bouton d'export dans le bloc Gestion" do
        visit admin_evaluation_eva_path(evaluation_eva)

        within "#action_items_sidebar_section" do
          expect(page).to have_link(
            I18n.t("admin.evaluations_eva.action_items.exporter"),
            href: /\A#{Regexp.escape(admin_evaluation_eva_path(evaluation_eva, format: :pdf))}/
          )
        end
      end
    end

    context "accompagnement du bénéficiaire" do
      let(:evaluation_eva) do
        create(:evaluation, :eva, campagne: ma_campagne,
                                  synthese_competences_de_base: synthese)
      end
      let(:titre) { I18n.t("admin.evaluations_eva.suivi_beneficiaire.titre") }

      context "quand un illettrisme potentiel est détecté" do
        let(:synthese) { :illettrisme_potentiel }

        it "place la section juste sous les détails, avant le déroulement de la passation" do
          visit admin_evaluation_eva_path(evaluation_eva)

          expect(page).to have_css(".details-evaluation + #suivi_beneficiaire")
          expect(page).to have_css(
            "#suivi_beneficiaire + .evaluation__restitution-globale #evaluation__deroulement"
          )
          expect(page).to have_css("#suivi_beneficiaire h2", text: titre)
        end

        it "propose la section en 2e entrée du menu latéral" do
          visit admin_evaluation_eva_path(evaluation_eva)

          expect(page).to have_css(
            ".menu-transverse li:nth-child(2) a[href='#suivi_beneficiaire']",
            text: I18n.t("admin.evaluations_eva.suivi_beneficiaire.titre_menu_lateral")
          )
        end
      end

      context "quand aucun illettrisme potentiel n'est détecté" do
        let(:synthese) { :socle_clea }

        it "n'affiche ni la section ni son entrée dans le menu" do
          visit admin_evaluation_eva_path(evaluation_eva)

          expect(page).to have_no_css("#suivi_beneficiaire")
          expect(page).to have_no_css(".menu-transverse a[href='#suivi_beneficiaire']")
        end
      end
    end

    context "évaluation anonyme" do
      let(:beneficiaire) { create(:beneficiaire, anonymise_le: Time.current) }
      let(:evaluation_eva) do
        create(:evaluation, :eva, campagne: ma_campagne, beneficiaire: beneficiaire)
      end

      it "prévient que l'évaluation est anonyme" do
        visit admin_evaluation_eva_path(evaluation_eva)

        expect(page).to have_content(I18n.t("admin.evaluations.evaluation_anonyme"))
      end
    end

    context 'situation plan de la ville' do
      let!(:mon_evaluation_plan_de_la_ville) { create :evaluation, :eva, campagne: campagne }
      let!(:partie) do
        create :partie, situation: plan_de_la_ville, evaluation: mon_evaluation_plan_de_la_ville
      end

      # evaluation avec positionnement
      let(:bienvenue) { create(:situation_bienvenue, questionnaire: questionnaire) }
      let(:plan_de_la_ville) { create(:situation_plan_de_la_ville) }
      let(:campagne) do
        create :campagne, compte: Compte.first, parcours_type: parcours_type
      end

      before do
        campagne.situations_configurations.create situation: plan_de_la_ville
      end

      context 'quand elle est terminée' do
        before do
          create :evenement_demarrage, partie: partie
          create :evenement_fin_situation, partie: partie
          visit admin_evaluation_eva_path(mon_evaluation_plan_de_la_ville)
        end

        it 'affiche une restitution' do
          expect(page).to have_content 'Maîtrise des fondamentaux de l’informatique'
        end
      end

      context "quand elle n'est pas terminée" do
        before do
          create :evenement_demarrage, partie: partie
        end

        it "n'affiche pas de restitution si la situation n'est par terminée" do
          visit admin_evaluation_eva_path(mon_evaluation_plan_de_la_ville)
          expect(page).not_to have_content 'Maîtrise des fondamentaux de l’informatique'
        end
      end
    end

    context 'situation bienvenue' do
      let!(:mon_evaluation_bienvenue) { create :evaluation, :eva, campagne: campagne_bienvenue }
      let!(:partie_bienvenue) do
        create :partie, situation: bienvenue, evaluation: mon_evaluation_bienvenue
      end
      let!(:evenement_bienvenue) { create :evenement_demarrage, partie: partie_bienvenue }
      let(:questionnaire) { create :questionnaire, questions: [] }

      # evaluation avec positionnement
      let(:bienvenue) { create(:situation_bienvenue, questionnaire: questionnaire) }
      let(:plan_de_la_ville) { create(:situation_plan_de_la_ville) }
      let(:campagne_bienvenue) do
        create :campagne, compte: Compte.first, parcours_type: parcours_type
      end
      let(:quetionnaire_auto) { create :questionnaire, :sociodemographique_autopositionnement }

      context 'sans autopositionnement' do
        before do
          campagne_bienvenue.situations_configurations.create situation: bienvenue
        end

        it 'affiche les données données sociodémographqiues par défaut' do
          visit admin_evaluation_eva_path(mon_evaluation_bienvenue)
          expect(page).to have_content 'Situation'
          expect(page).to have_content 'Scolarité'
          expect(page).not_to have_content 'auto-positionnement'
          expect(page).to have_content 'Roger'
        end
      end

      context 'avec autopositionnement' do
        before do
          campagne_bienvenue.situations_configurations.create situation: bienvenue,
                                                              questionnaire: quetionnaire_auto
        end

        it "affiche l'auto_positionnement en plus" do
          visit admin_evaluation_eva_path(mon_evaluation_bienvenue)
          expect(page).to have_content 'auto-positionnement'
          expect(page).to have_content 'Roger'
        end
      end
    end

    context 'situation cafe de la place' do
      let!(:mon_evaluation_litteratie) { create :evaluation, :eva, campagne: campagne }
      let!(:partie) do
        create :partie, situation: cafe_de_la_place, evaluation: mon_evaluation_litteratie
      end
      let(:cafe_de_la_place) { create(:situation_cafe_de_la_place) }
      let(:campagne) do
        create :campagne, compte: Compte.first, parcours_type: parcours_type
      end

      before do
        create :evenement_demarrage, partie: partie
      end

      it "n'affiche pas le bloc litteratie par défaut" do
        visit admin_evaluation_eva_path(mon_evaluation_litteratie)
        expect(page).not_to have_content 'Communiquer en français - Littératie'
      end

      it 'affiche le bloc litteratie si la situation est présente' do
        campagne.situations_configurations.create situation: cafe_de_la_place
        visit admin_evaluation_eva_path(mon_evaluation_litteratie)
        expect(page).to have_content 'Communiquer en français - Littératie'
      end

      context "quand la partie est interrompue après le bloc lecture" do
        before do
          campagne.situations_configurations.create situation: cafe_de_la_place
          create :evenement_reponse, partie: partie,
                                     donnees: { question: 'ALrd14', metacompetence: 'lecture',
                                                score: 1 }
          partie.update(metriques: { 'score_lecture' => 8,
                                     'score_comprehension' => 0,
                                     'score_production' => 0 })
        end

        it 'affiche les trois sous-profils, en indiquant ceux non calculés' do
          visit admin_evaluation_eva_path(mon_evaluation_litteratie)
          within('.sous-competence__litteratie', text: 'Lecture') do
            expect(page).to have_content 'vous avez des difficultés en lecture'
          end
          %w[Compréhension Production].each do |titre|
            within('.sous-competence__litteratie', text: titre) do
              expect(page).to have_content 'Ce profil n’a pas pu être calculé'
            end
          end
        end
      end
    end

    context 'situation place du marché' do
      let!(:mon_evaluation_numeratie) { create :evaluation, :eva, campagne: campagne }
      let!(:partie) do
        create :partie, situation: place_du_marche, evaluation: mon_evaluation_numeratie
      end
      let(:questionnaire) { create :questionnaire }
      let(:place_du_marche) { create(:situation_place_du_marche, questionnaire: questionnaire) }
      let(:campagne) do
        create :campagne, compte: Compte.first, parcours_type: parcours_type
      end

      before do
        campagne.situations_configurations.create situation: place_du_marche
        create :evenement_demarrage, partie: partie
      end

      it 'affiche le bloc numératie' do
        visit admin_evaluation_eva_path(mon_evaluation_numeratie)
        expect(page).to have_http_status(:success)
      end
    end

    context 'Rôle admin' do
      let(:role) { 'admin' }
      let!(:mon_evaluation) do
        create :evaluation,
               :eva,
               campagne: ma_campagne,
               created_at: 3.days.ago,
               synthese_competences_de_base: :ni_ni
      end
      let(:situation) { build(:situation_inventaire) }
      let!(:partie) { create :partie, situation: situation, evaluation: mon_evaluation }
      let!(:evenement) { create :evenement_demarrage, partie: partie }
      let(:restitution) { Restitution::Inventaire.new(ma_campagne, [ evenement ]) }

      it "n'affiche pas les situations jouées" do
        visit admin_evaluation_eva_path(mon_evaluation)
        expect(page).not_to have_content 'Selection Situation'
        expect(page).not_to have_content 'Inventaire'
      end

      it 'restitution sans auto_positionnement' do
        visit admin_evaluation_eva_path(mon_evaluation)
        expect(page).not_to have_content 'auto-positionnement'
        expect(page).to have_content 'Roger'
      end

      it 'restitution sans plan de la ville' do
        visit admin_evaluation_eva_path(mon_evaluation)
        expect(page).not_to have_content 'Maîtrise des fondamentaux de l’informatique'
      end

      describe 'en moquant restitution_globale :' do
        let(:restitution_globale) do
          instance_double(Restitution::GlobaleEva,
                 date: DateTime.now,
                 beneficiaire: 'Roger',
                 code_beneficiaire: 'ROG1234',
                 restitutions: [ restitution ])
        end

        before do
          competences = [ [ Competence::ORGANISATION_METHODE, Competence::NIVEAU_4 ] ]
          interpretations = [ [ Competence::ORGANISATION_METHODE, 4.0 ] ]
          allow(restitution_globale).to receive_messages(
            niveaux_competences: competences,
            interpretations_competences_transversales: interpretations,
            structure: 'structure'
          )
          allow(restitution_globale).to receive(:synthese)
          allow(restitution_globale).to receive(:synthese_diagnostic)
          allow(restitution_globale).to receive(:synthese_positionnement_litteratie)
          allow(restitution_globale).to receive(:synthese_positionnement_numeratie)
          allow(FabriqueRestitution).to receive(:restitution_globale)
            .and_return(restitution_globale)
          allow(restitution_globale).to receive(:selectionne_derniere_restitution)
        end

        describe 'affiche le niveau global de litteratie et numératie' do
          before do
            allow(restitution_globale).to receive(:interpretations_niveau2).and_return([])
          end

          it 'affiche deux niveaux différents pour litteratie et numératie CEFR' do
            mon_evaluation.update(niveau_cefr: :A1, niveau_cnef: :X1)
            visit admin_evaluation_eva_path(mon_evaluation)
            expect(page).to have_xpath("//img[@alt='Niveau A1']")
            expect(page).to have_xpath("//img[@alt='Niveau X1']")
          end

          it 'affiche deux niveaux différents pour litteratie et numératie ANLCI' do
            mon_evaluation.update(niveau_anlci_litteratie: :profil3,
                                  niveau_anlci_numeratie: :profil4)
            visit admin_evaluation_eva_path(mon_evaluation)
            expect(page).to have_xpath("//img[@alt='Profil 3']")
            expect(page).to have_xpath("//img[@alt='Profil 4']")
          end

          it "affiche que le score n'a pas pu être calculé" do
            mon_evaluation.update(niveau_cefr: nil, niveau_cnef: nil)
            visit admin_evaluation_eva_path(mon_evaluation)
            expect(page).to have_content "Votre score n'a pas pu être calculé"
          end

          it "Socle cléa en cours d'acquisition" do
            allow(restitution_globale).to receive(:synthese_diagnostic)
              .and_return('socle_clea')
            visit admin_evaluation_eva_path(mon_evaluation)
            expect(page).to have_content 'Certification Cléa indiquée'
          end

          it "Potentiellement en situation d'illettrisme" do
            allow(restitution_globale).to receive(:synthese_diagnostic)
              .and_return('illettrisme_potentiel')
            visit admin_evaluation_eva_path(mon_evaluation)
            expect(page).to have_content 'Formation vivement recommandée'
          end
        end

        describe 'affiche le niveau des metacompétences' do
          it 'de litteratie et numératie' do
            allow(restitution_globale).to receive(:interpretations_niveau2)
              .with(:litteratie)
              .and_return([ { score_ccf: :palier0 } ])
            allow(restitution_globale).to receive(:interpretations_niveau2)
              .with(:numeratie)
              .and_return([ { score_numeratie: :palier0 } ])
            visit admin_evaluation_eva_path(mon_evaluation)

            expect(page).to have_content 'Connaissance et compréhension du français'
            expect(page).to have_content 'des progrès à faire'

            expect(page).to have_content 'Compétences mathématiques'
          end
        end
      end
    end

    context "quand l'evaluation est terminée" do
      let(:evaluation_terminee) do
        create :evaluation,
               :eva,
               :terminee,
               campagne: ma_campagne
      end

      context 'Rôle admin' do
        let(:role) { 'admin' }

        before do
          mon_compte.update role: role
          visit admin_evaluation_eva_path evaluation_terminee
        end

        it { expect(page).not_to have_content 'Terminée le' }
        it { expect(page).not_to have_content 'Temps total' }
      end

      context 'Rôle superadmin' do
        let(:role) { 'superadmin' }

        before do
          mon_compte.update role: role
          visit admin_evaluation_eva_path evaluation_terminee
        end

        it { expect(page).to have_content 'Terminée le' }
        it { expect(page).to have_content 'Temps total' }
        it { expect(page).to have_content 'Statut' }
      end
    end

    context "quand l'évaluation est pour un parcours positionnement" do
      let(:campagne_positionnement) do
        create :campagne, :avec_parcours_positionnement, compte: mon_compte
      end
      let(:evaluation) { create :evaluation, :eva, campagne: campagne_positionnement }

      before do
        visit admin_evaluation_eva_path(evaluation)
      end

      it { expect(page).not_to have_content 'Vos compétences en français et mathématiques' }
      it { expect(page).not_to have_content 'Correspondance avec l’ANLCI' }
    end

    describe 'suppression' do
      let(:evaluation) { create :evaluation, :eva, campagne: ma_campagne }
      let(:situation) { create :situation_tri }
      let!(:partie) { create :partie, situation: situation, evaluation: evaluation }
      let!(:evenement) { create :evenement, partie: partie }

      before { visit admin_evaluation_eva_path(evaluation) }

      it do
        find("#action_items_sidebar_section a[href='#{admin_evaluation_eva_path(evaluation)}']")
          .click
        expect(evaluation.reload.deleted?).to be true
        expect(page.current_url).to eql(admin_evaluations_eva_url)
      end
    end
  end

  describe 'Edition' do
    let(:evaluation) { create :evaluation, :eva, campagne: ma_campagne }
    let!(:mon_collegue) do
      create :compte_admin, structure: mon_compte.structure, prenom: 'Liam', nom: 'Mercier'
    end
    let!(:campagne_autre_structure) { create :campagne, libelle: 'Campagne autre structure' }
    let!(:collegue_autre_structure) do
      create :compte_conseiller,
             :structure_avec_admin,
             nom: 'collègue autre structure'
    end

    context 'Superadmin' do
      let(:role) { 'superadmin' }

      before do
        connecte(mon_compte)
        visit edit_admin_evaluation_eva_path(evaluation)
      end

      context "peut changer de campagne" do
        it do
          within('#evaluation_eva_campagne_input') { select 'Campagne autre structure' }
          click_on 'Enregistrer'
          expect(evaluation.reload.campagne.libelle).to eq 'Campagne autre structure'
        end
      end

      context "ne peut pas enregistrer sans campagne" do
        it do
          within('#evaluation_eva_campagne_input') { select '' }
          click_on 'Enregistrer'
          expect(evaluation.reload.campagne.libelle).to eq ma_campagne.libelle
        end
      end

      context 'responsable de suivi' do
        it 'affiche les conseillers de la structure' do
          within('#evaluation_eva_responsable_suivi_input') do
            expect(page).not_to have_content('collègue autre structure')
            expect(page).to have_content(mon_compte.nom_complet)
            expect(page).to have_content(mon_collegue.nom_complet)
          end
        end

        it 'peut modifier le responsable suivi' do
          within('#evaluation_eva_responsable_suivi_input') do
            select mon_collegue.nom_complet
          end
          click_on 'Enregistrer'
          expect(evaluation.reload.responsable_suivi).to eq mon_collegue
        end
      end
    end

    context 'Admin' do
      let!(:campagne_meme_structure) do
        create :campagne, compte: mon_collegue, libelle: 'Campagne même structure'
      end

      before do
        connecte(mon_compte)
        visit edit_admin_evaluation_eva_path(evaluation)
      end

      it "me permet de modifier la campagne parmi celles auxquelles j'ai accès" do
        within('#evaluation_eva_campagne_input') do
          expect(page).not_to have_content('Campagne autre structure')
          select 'Campagne même structure'
        end
        click_on 'Enregistrer'
        expect(evaluation.reload.campagne.libelle).to eq 'Campagne même structure'
      end

      context 'responsable de suivi' do
        it 'affiche uniquement les conseillers de ma structure' do
          within('#evaluation_eva_responsable_suivi_input') do
            expect(page).not_to have_content('collègue autre structure')
            expect(page).to have_content(mon_compte.nom_complet)
            expect(page).to have_content(mon_collegue.nom_complet)
          end
        end

        it 'peut modifier le responsable suivi' do
          within('#evaluation_eva_responsable_suivi_input') do
            select mon_collegue.nom_complet
          end
          click_on 'Enregistrer'
          expect(evaluation.reload.responsable_suivi).to eq mon_collegue
        end
      end
    end
  end
end

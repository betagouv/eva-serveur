require 'rails_helper'

describe 'Admin - Structure administrative', type: :feature do
  context 'en tant que superadmin' do
    let(:compte_superadmin) { create(:compte_superadmin) }
    let!(:opco) { create(:opco, nom: "OPCO Test") }
    let!(:structure) {
          create :structure_administrative, :avec_admin, nom: 'Ma structure',
  siret: '12345678901234'
        }

    before { connecte(compte_superadmin) }

    describe 'index' do
      before { visit admin_structures_administratives_path }

      it { expect(page).to have_content 'Ma structure' }

      it "remplace le panneau latéral par la barre de filtres, création à droite du titre" do
        expect(page).not_to have_css("#filters_sidebar_section")
        expect(page).to have_css(
          "#structures-filtres + [data-filtres-liste-zone=resultats] > .fr-table"
        )
        %w[usage region periode].each do |filtre|
          expect(page).to have_button(I18n.t("admin.structures.filtres.#{filtre}"))
        end
        expect(page).not_to have_button(I18n.t("admin.structures.filtres.type_structure"))
        expect(page).to have_css("#titlebar_right a.fr-btn.fr-btn--primary.fr-btn--sm",
                                 text: I18n.t("admin.structures.titre.nouvelle"))
      end

      describe 'filtres' do
        let!(:structure_evapro) do
          create :structure_administrative, nom: 'Structure Evapro',
                                            usage: AvecUsage::USAGE_EVAPRO
        end
        let!(:structure_eva) do
          create :structure_administrative, nom: "Structure bénéficiaires", usage: AvecUsage::USAGE_EVA
        end

        it 'recherche par nom' do
          fill_in I18n.t("admin.structures.filtres.rechercher"), with: "evapro"
          click_button I18n.t("admin.structures.filtres.lancer_recherche")

          expect(page).to have_content 'Structure Evapro'
          expect(page).not_to have_content 'Structure bénéficiaires'
        end

        it "rappelle la saisie quand la recherche ne trouve aucune structure" do
          fill_in I18n.t("admin.structures.filtres.rechercher"), with: "introuvable"
          click_button I18n.t("admin.structures.filtres.lancer_recherche")

          expect(page).to have_content I18n.t("admin.filtres_liste.aucun_resultat.recherche",
                                              recherche: "introuvable")
        end

        it 'ne liste que les structures ayant cet usage' do
          visit admin_structures_administratives_path(q: { usage_in: [ AvecUsage::USAGE_EVAPRO ] })

          expect(page).to have_content 'Structure Evapro'
          expect(page).not_to have_content 'Structure bénéficiaires'
          expect(page).to have_content I18n.t("admin.structures.liste.nombre_structures", count: 1)
        end
      end

      describe 'colonne usage' do
        it "affiche l'usage traduit dans un badge" do
          expect(page).to have_css(
            "td .fr-badge.fr-badge--blue-cumulus",
            text: I18n.t("activerecord.attributes.structure.usage.eva")
          )
        end
      end
    end

    describe 'show' do
      let(:statut_validation) { :en_attente }

      let!(:compte) do
        create :compte, structure: structure, statut_validation: statut_validation,
role: :conseiller
      end

      before { visit admin_structure_administrative_path(structure) }

      describe 'Ma structure' do
        it { expect(page).to have_content structure.nom }

        it do
          message = 'Ici vous pouvez gérer votre structure et vos collègues ayant accès à eva.'
          expect(page).to have_content message
        end
      end

      context 'en tant que Chargé de mission régionale' do
        let(:compte_courant) { create(:compte_charge_mission_regionale, structure: structure) }

        it { expect(page).to have_content structure.nom }
      end

      context "en tant qu'admin" do
        let(:compte_courant) { create(:compte_admin, structure: structure) }

        it { expect(page).to have_content structure.nom }
      end

      context 'bloc statistiques OPCO' do
        let!(:structure) do
          create(
            :structure_administrative,
            :avec_admin
          )
        end

        it "affiche le dashboard metabase" do
          visit admin_structure_administrative_path(structure)

          expect(page).not_to have_css("#bloc-statistiques-opco")
          expect(page).to have_css("#bloc-statistiques")
        end
      end

      describe "usage" do
        let!(:structure) do
          create :structure_administrative, :avec_admin, usage: AvecUsage::USAGE_EVAPRO
        end

        it "affiche l'usage traduit dans un badge" do
          visit admin_structure_administrative_path(structure)

          expect(page).to have_css(
            ".fr-badge",
            text: I18n.t("activerecord.attributes.structure.usage.evapro")
          )
        end
      end

      context "bloc membres - invitation" do
          let!(:structure) do
            create(
              :structure_administrative,
              :avec_admin
            )
          end

        it "n'affiche pas le bouton envoyer une invitation" do
          visit admin_structure_administrative_path(structure)

          expect(page).not_to have_content("Envoyer une invitation")
        end
      end
    end

    describe 'création' do
      it 'permet de créer une structure avec le même SIRET' do
        visit new_admin_structure_administrative_path

        fill_in :structure_administrative_nom, with: 'Nouvelle structure'
        fill_in :structure_administrative_siret, with: '12345678901234'
        click_on 'Créer une structure'

        structure = Structure.order(:created_at).last
        expect(structure.nom).to eq 'Nouvelle structure'
        expect(structure.siret).to eq '12345678901234'
        expect(structure.usage).to eq AvecUsage::USAGE_EVA
      end
    end

    describe 'modification' do
      let!(:structure_a_modifier) { create(:structure_administrative, siret: '98765432109876') }

      it 'permet de modifier le SIRET pour un SIRET déjà utilisé' do
        visit edit_admin_structure_administrative_path(structure_a_modifier)

        fill_in :structure_administrative_siret, with: '12345678901234'
        click_on 'Modifier'

        structure_a_modifier.reload
        expect(structure_a_modifier.siret).to eq '12345678901234'
      end

      it "permet de choisir l'usage Evapro" do
        visit edit_admin_structure_administrative_path(structure_a_modifier)

        choose I18n.t("activerecord.attributes.structure.usage.evapro")
        click_on 'Modifier'

        expect(structure_a_modifier.reload.usage).to eq AvecUsage::USAGE_EVAPRO
      end
    end
  end

  context 'en tant que admin' do
    let!(:structure) { create(:structure_administrative, siret: '12345678901234') }
    let!(:compte_admin) { create(:compte_admin, structure: structure) }

    before { connecte(compte_admin) }

    describe 'create' do
      it 'ne permet pas de créer une structure' do
        visit new_admin_structure_administrative_path

        expect(page).to have_content "Vous n'êtes pas autorisé à exécuter cette action"
      end
    end

    describe 'update' do
      it 'ne permet pas de modifier une structure avec un même SIRET deja affecté' do
        create :structure_administrative, siret: '12345678901212'
        visit edit_admin_structure_administrative_path(structure)
        fill_in :structure_administrative_siret, with: '12345678901212'
        click_on 'Modifier'

        expect(page).to have_content "Ce SIRET est déjà utilisé"
        expect(structure.reload.siret).to eq '12345678901234'
      end
    end
  end
end

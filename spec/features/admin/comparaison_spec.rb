require 'rails_helper'

describe 'Admin - Comparaison', type: :feature do
  let(:compte) { create :compte }
  let(:beneficiaire) { create :beneficiaire }
  let(:evaluations) do
    [
      create(:evaluation, :eva, beneficiaire: beneficiaire),
      create(:evaluation, :eva, beneficiaire: beneficiaire)
    ]
  end

  before { connecte(compte) }

  describe 'index' do
    before do
      visit(admin_comparaison_path(
        beneficiaire_id: beneficiaire.id, evaluation_ids: evaluations.map(&:id)
      ))
    end

    it do
      expect(page).to have_http_status(200)
      expect(page).to have_content 'Comparer les évaluations'
    end
  end

  describe 'download_pdf' do
    it 'enqueue la génération en tâche de fond et répond en JSON avec le jeton (AJAX)' do
      page.driver.header 'X-Requested-With', 'XMLHttpRequest'

      expect do
        visit admin_comparaison_download_pdf_path(
          beneficiaire_id: beneficiaire.id, evaluation_ids: evaluations.map(&:id), format: :pdf
        )
      end.to have_enqueued_job(Pdf::GenerationJob)

      json = JSON.parse(page.body)
      expect(json['token']).to be_present
      expect(Pdf::GenerationToken.compte_id(json['token'])).to eq(compte.id)
    end
  end

  describe "périmètre de lecture du compte connecté" do
    let(:structure) { create :structure_locale, :avec_admin }
    let(:autre_structure) { create :structure_locale }
    let(:collegue) { create :compte_conseiller, structure: structure }
    let(:compte_autre_structure) { create :compte_admin, structure: autre_structure }
    let(:campagne_du_compte) { create :campagne, compte: compte }
    let(:campagne_publique_collegue) { create :campagne, compte: collegue, privee: false }
    let(:campagne_autre_structure) { create :campagne, compte: compte_autre_structure }
    let(:evaluation_du_compte) do
      create :evaluation, :eva, beneficiaire: beneficiaire, campagne: campagne_du_compte
    end
    let(:evaluation_collegue) do
      create :evaluation, :eva, beneficiaire: beneficiaire, campagne: campagne_publique_collegue
    end
    let(:evaluation_autre_structure) do
      create :evaluation, :eva, beneficiaire: beneficiaire, campagne: campagne_autre_structure
    end
    let(:beneficiaire_autre_structure) { create :beneficiaire }

    before do
      create :evaluation, :eva, beneficiaire: beneficiaire_autre_structure,
                                campagne: campagne_autre_structure
      allow(ComparaisonEvaluations).to receive(:new).and_call_original
    end

    def visite_comparaison(beneficiaire, evaluations)
      visit(admin_comparaison_path(
        beneficiaire_id: beneficiaire.id, evaluation_ids: evaluations.map(&:id)
      ))
    end

    def telecharge_pdf(beneficiaire, evaluations)
      page.driver.header "X-Requested-With", "XMLHttpRequest"
      visit admin_comparaison_download_pdf_path(
        beneficiaire_id: beneficiaire.id, evaluation_ids: evaluations.map(&:id), format: :pdf
      )
    end

    context "avec un conseiller dont l'inscription est acceptée" do
      let(:compte) { create :compte_conseiller, :acceptee, structure: structure }

      it "ne compare que les évaluations de son périmètre" do
        visite_comparaison(beneficiaire,
                           [ evaluation_du_compte, evaluation_collegue,
                             evaluation_autre_structure ])

        expect(ComparaisonEvaluations).to have_received(:new)
          .with(contain_exactly(evaluation_du_compte, evaluation_collegue))
      end

      it "refuse l'affichage d'un bénéficiaire hors de son périmètre" do
        visite_comparaison(beneficiaire_autre_structure, [ evaluation_du_compte ])

        expect(page).to have_http_status(:not_found)
      end

      it "refuse l'export PDF d'un bénéficiaire hors de son périmètre" do
        expect do
          telecharge_pdf(beneficiaire_autre_structure, [ evaluation_du_compte ])
        end.not_to have_enqueued_job(Pdf::GenerationJob)

        expect(page).to have_http_status(:not_found)
      end

      it "n'exporte en PDF que les évaluations de son périmètre" do
        telecharge_pdf(beneficiaire, [ evaluation_du_compte, evaluation_autre_structure ])

        expect(ComparaisonEvaluations).to have_received(:new)
          .with(contain_exactly(evaluation_du_compte))
      end
    end

    context "avec un conseiller en attente exempté de la restriction d'accès" do
      let(:compte) do
        create :compte_conseiller, :en_attente, :exempte_restriction_acces_attente,
               structure: structure
      end

      it "ne compare pas les évaluations des campagnes publiques de sa structure" do
        visite_comparaison(beneficiaire, [ evaluation_du_compte, evaluation_collegue ])

        expect(ComparaisonEvaluations).to have_received(:new)
          .with(contain_exactly(evaluation_du_compte))
      end
    end

    context "avec un admin de structure" do
      let(:compte) { create :compte_admin, structure: structure }
      let(:campagne_privee_collegue) { create :campagne, compte: collegue, privee: true }
      let(:evaluation_privee_collegue) do
        create :evaluation, :eva, beneficiaire: beneficiaire, campagne: campagne_privee_collegue
      end

      it "compare les évaluations de sa structure mais pas celles d'une autre" do
        visite_comparaison(beneficiaire,
                           [ evaluation_privee_collegue, evaluation_autre_structure ])

        expect(ComparaisonEvaluations).to have_received(:new)
          .with(contain_exactly(evaluation_privee_collegue))
      end
    end
  end

  describe "affichage des explications littératie" do
    let(:campagne) { create(:campagne) }

    let(:evaluation_1) do
      create(
        :evaluation, beneficiaire: beneficiaire,
        campagne: campagne,
        debutee_le: Date.new(2026, 1, 10),
        terminee_le: Date.new(2026, 1, 15)
      )
    end
    let(:evaluation_2) do
      create(
        :evaluation, beneficiaire: beneficiaire,
        campagne: campagne,
        debutee_le: Date.new(2026, 2, 10),
        terminee_le: Date.new(2026, 2, 15)
      )
    end

    before do
      comparaison_evaluations = instance_double(ComparaisonEvaluations)

      allow(ComparaisonEvaluations).to receive(:new).and_return(comparaison_evaluations)
      allow(comparaison_evaluations).to receive(:valid?).and_return(true)
      allow(comparaison_evaluations).to receive(:tableau_comparaison)
        .with(:litteratie)
        .and_return(tableau_litteratie)
      allow(comparaison_evaluations).to receive(:tableau_comparaison)
        .with(:numeratie)
        .and_return([])
    end

    context "avec une seule passation" do
      let(:tableau_litteratie) do
        [
          { evaluation: evaluation_1, profil: :profil2, restitution: nil, sous_competences: {} },
          { evaluation: nil }
        ]
      end

      it "affiche un seul paragraphe littératie" do
        visit(admin_comparaison_path(
          beneficiaire_id: beneficiaire.id, evaluation_ids: [ evaluation_1.id ]
        ))

        expect(page).to have_css(".page-comparaison__texte-profil", text: "la personne évaluée")
        expect(page).to have_content(I18n.t("admin.comparaison.litteratie.textes_profils.profil2"))
      end
    end

    context "avec deux passations et profils identiques" do
      let(:tableau_litteratie) do
        [
          { evaluation: evaluation_1, profil: :profil4, restitution: nil,
            sous_competences: {}
          },
          { evaluation: evaluation_2, profil: :profil4, restitution: nil,
            sous_competences: {}
          }
        ]
      end

      it "affiche la phrase de maintien sur le second paragraphe" do
        visit(admin_comparaison_path(
          beneficiaire_id: beneficiaire.id, evaluation_ids: [ evaluation_1.id, evaluation_2.id ]
        ))

        expect(page).to have_content("maintient un niveau général identique")
        expect(page).to have_content("Profil 4")
      end
    end
  end

  describe "affichage des explications numératie" do
    let(:campagne) { create(:campagne) }

    let(:evaluation_1) do
      create(
        :evaluation, beneficiaire: beneficiaire,
        campagne: campagne,
        debutee_le: Date.new(2026, 1, 10),
        terminee_le: Date.new(2026, 1, 15)
      )
    end
    let(:evaluation_2) do
      create(
        :evaluation, beneficiaire: beneficiaire,
        campagne: campagne,
        debutee_le: Date.new(2026, 2, 10),
        terminee_le: Date.new(2026, 2, 15)
      )
    end

    before do
      comparaison_evaluations = instance_double(ComparaisonEvaluations)

      allow(ComparaisonEvaluations).to receive(:new).and_return(comparaison_evaluations)
      allow(comparaison_evaluations).to receive(:valid?).and_return(true)
      allow(comparaison_evaluations).to receive(:tableau_comparaison)
        .with(:litteratie)
        .and_return([])
      allow(comparaison_evaluations).to receive(:tableau_comparaison)
        .with(:numeratie)
        .and_return(tableau_numeratie)
    end

    context "avec une seule passation" do
      let(:tableau_numeratie) do
        [
          { evaluation: evaluation_1, profil: :profil2, restitution: nil, sous_competences: {} },
          { evaluation: nil }
        ]
      end

      it "affiche un seul paragraphe numératie" do
        visit(admin_comparaison_path(
          beneficiaire_id: beneficiaire.id, evaluation_ids: [ evaluation_1.id ]
        ))

        expect(page).to have_css(".page-comparaison__texte-profil", text: "la personne évaluée")
        expect(page).to have_content(I18n.t("admin.comparaison.numeratie.textes_profils.profil2"))
      end
    end

    context "avec deux passations et profils identiques" do
      let(:tableau_numeratie) do
        [
          { evaluation: evaluation_1, profil: :profil4_plus, restitution: nil,
            sous_competences: {}
          },
          { evaluation: evaluation_2, profil: :profil4_plus, restitution: nil,
            sous_competences: {}
          }
        ]
      end

      it "affiche la phrase de maintien sur le second paragraphe" do
        visit(admin_comparaison_path(
          beneficiaire_id: beneficiaire.id, evaluation_ids: [ evaluation_1.id, evaluation_2.id ]
        ))

        expect(page).to have_content("maintient un niveau général identique")
        expect(page).to have_content("Profil 4+")
      end
    end
  end
end

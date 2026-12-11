require "rails_helper"

describe "Admin Évaluations EvaPro", type: :request do
  let(:structure) { create :structure_locale, :eva_pro, nom: "Entreprise Martin" }
  let(:autre_structure) { create :structure_locale, :eva_pro, nom: "Entreprise Durand" }
  let(:campagne) do
    create :campagne, :avec_parcours_evapro, compte: create(:compte, structure: structure)
  end
  let(:autre_campagne) do
    create :campagne, :avec_parcours_evapro, compte: create(:compte, structure: autre_structure)
  end
  let(:compte) { create :compte_superadmin }

  before do
    create :evaluation, :evapro, campagne: campagne,
                                 beneficiaire: create(:beneficiaire, nom: "Léa Ancienne"),
                                 debutee_le: Date.new(2026, 1, 10)
    create :evaluation, :evapro, campagne: autre_campagne,
                                 beneficiaire: create(:beneficiaire, nom: "Paul Récent"),
                                 debutee_le: Date.new(2026, 6, 10)
    sign_in compte
    # N+1 sur structure.opco dans la colonne de droite, retirée à l'étape suivante
    Bullet.enable = false
  end

  after { Bullet.enable = true }

  describe "GET index" do
    it "affiche la barre de filtres au-dessus du tableau, sans panneau de filtres à droite" do
      get admin_evaluations_evapro_path

      expect(response.body).to include('id="evaluations-filtres"')
      expect(response.body).to include('data-filtres-liste-zone="resultats"')
      expect(response.body).not_to include('id="filters_sidebar_section"')
    end

    it "filtre par compte sur le nom, sans tenir compte des accents" do
      get admin_evaluations_evapro_path(q: { beneficiaire_nom_contient: "lea" })

      expect(response.body).to include("Léa Ancienne")
      expect(response.body).not_to include("Paul Récent")
    end

    it "filtre sur la période de début de l'évaluation" do
      get admin_evaluations_evapro_path(q: { debutee_le_gteq: "2026-06-01",
                                             debutee_le_lteq: "2026-06-30" })

      expect(response.body).to include("Paul Récent")
      expect(response.body).not_to include("Léa Ancienne")
    end

    it "filtre sur la structure locale" do
      get admin_evaluations_evapro_path(q: { campagne_compte_structure_id_eq: structure.id })

      expect(response.body).to include("Léa Ancienne")
      expect(response.body).not_to include("Paul Récent")
    end

    it "affiche les filtres appliqués en tags" do
      get admin_evaluations_evapro_path(q: { beneficiaire_nom_contient: "lea",
                                             campagne_compte_structure_id_eq: structure.id })

      expect(response.body).to include(
        I18n.t("admin.evaluations_evapro.filtres.tags.recherche", valeur: "lea")
      )
      expect(response.body).to include(
        I18n.t("admin.evaluations_evapro.filtres.tags.structure", valeur: "Entreprise Martin")
      )
    end

    it "propose l'export xls sous le tableau, avec les filtres appliqués" do
      get admin_evaluations_evapro_path(q: { beneficiaire_nom_contient: "lea" })

      pied = Nokogiri::HTML(response.body).at_css(".fr-table__footer")
      lien = pied.at_css("a", text: I18n.t("active_admin.action_items.telechargement_xls.libelle"))
      expect(lien["href"]).to eq admin_evaluations_evapro_path(
        format: :xls, q: { beneficiaire_nom_contient: "lea" }
      )
    end

    context "quand le compte n'est ni ANLCI ni rattaché à une structure administrative" do
      let(:compte) { create :compte_admin, structure: structure }

      it "ne propose pas le filtre Structure locale" do
        get admin_evaluations_evapro_path

        expect(response.body).to include('id="evaluations-filtres"')
        expect(response.body).not_to include('id="filtre-structure"')
      end
    end
  end
end

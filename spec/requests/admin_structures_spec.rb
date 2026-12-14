require "rails_helper"

describe "Admin Structures", type: :request do
  let(:compte) { create :compte_superadmin }

  before { sign_in compte }

  {
    "structures locales" => :admin_structures_locales_path,
    "structures administratives" => :admin_structures_administratives_path,
    "structures OPCO" => :admin_structures_opcos_path
  }.each do |liste, chemin|
    it "affiche les #{liste} dans un tableau DSFR, avec la barre de filtres au-dessus" do
      get public_send(chemin)

      expect(response.body).to include('id="structures-component"')
      expect(response.body).to include('id="structures-filtres"')
    end
  end

  describe "filtre Statistiques des structures locales" do
    it "le propose aux superadmins, avec les compteurs" do
      get admin_structures_locales_path(scope: "actives")

      expect(response.body).to include('id="filtre-statistiques"')
      %w[all sans_campagne pas_vraiment_utilisatrices non_activees actives inactives
         abandonnistes].each do |statut|
        expect(response.body).to include(I18n.t("admin.structures.filtres.statistiques.#{statut}"))
      end
      libelle = I18n.t("admin.structures.filtres.statistiques.actives")
      expect(response.body).to include("#{libelle} (0)")
      expect(response.body).to match(/value="actives"[^>]*checked/)
      expect(response.body).not_to include('class="table_tools"')
    end

    it "sélectionne Tout par défaut" do
      get admin_structures_locales_path

      expect(response.body).to match(/value="all"[^>]*checked/)
    end

    it "ne l'affiche pas hors superadmin" do
      sign_in create(:compte_admin, structure: create(:structure_locale))

      get admin_structures_locales_path

      expect(response.body).not_to include('id="filtre-statistiques"')
    end
  end

  describe "compteurs et tag du filtre Statistiques" do
    let!(:structure) { create :structure_locale }

    before do
      campagne = create :campagne, compte: create(:compte_admin, structure: structure)
      create_list :evaluation, 2, campagne: campagne
    end

    it "compte les structures, pas leurs évaluations" do
      get admin_structures_locales_path

      tout = I18n.t("admin.structures.filtres.statistiques.all")
      non_activees = I18n.t("admin.structures.filtres.statistiques.non_activees")
      expect(response.body).to include("#{tout} (#{StructureLocale.count})")
      expect(response.body).to include("#{non_activees} (1)")
    end

    it "affiche la statistique choisie en tag, retirée avec la réinitialisation" do
      get admin_structures_locales_path(scope: "non_activees")

      libelle = I18n.t("admin.structures.filtres.tags.statistiques",
                       valeur: I18n.t("admin.structures.filtres.statistiques.non_activees"))
      page = Capybara.string(response.body)
      expect(page.find("a.fr-tag--dismiss", text: libelle)[:href]).not_to include("scope=")
      reinitialiser = page.find_link(I18n.t("admin.filtres_liste.reinitialiser"))
      expect(reinitialiser[:href]).not_to include("scope=")
    end
  end

  it "filtre les structures locales selon leurs statistiques" do
    sans_campagne = create :structure_locale, nom: "Structure sans campagne"
    avec_campagne = create :structure_locale, nom: "Structure avec campagne"
    create :campagne, compte: create(:compte_admin, structure: avec_campagne)

    get admin_structures_locales_path(scope: "sans_campagne")

    expect(response.body).to include(sans_campagne.nom)
    expect(response.body).not_to include(avec_campagne.nom)
  end

  it "ne calcule qu'une fois l'activité des structures pour les statistiques" do
    requetes = []
    abonnement = ActiveSupport::Notifications.subscribe("sql.active_record") do |*, donnees|
      sql = donnees[:sql]
      if sql.include?("COUNT(evaluations.id)") && !sql.include?("AS nombre_evaluations")
        requetes << sql
      end
    end

    get admin_structures_locales_path(scope: "actives")

    expect(requetes.size).to eq 1
  ensure
    ActiveSupport::Notifications.unsubscribe(abonnement)
  end
end

require "rails_helper"

describe "Admin Comptes", type: :request do
  let(:compte) { create :compte_superadmin }

  before { sign_in compte }

  describe "GET index" do
    it "affiche le tableau DSFR avec la barre de filtres au-dessus, sans barre latérale" do
      get admin_comptes_path

      expect(response.body).to include("<title>Comptes | eva</title>")
      expect(response.body).to include('id="comptes-filtres"')
      expect(response.body).to include('id="comptes-component"')
      expect(response.body).to include("data-filtres-liste-conteneur")
      expect(response.body).to include('data-filtres-liste-zone="resultats"')
      expect(response.body).not_to include('id="filters_sidebar_section"')
      expect(response.body).not_to include('id="action_items_sidebar_section"')
    end

    it "propose au superadmin le filtre Statistiques" do
      get admin_comptes_path(scope: "actives")

      expect(response.body).to include('id="filtre-statistiques"')
      libelle = I18n.t("admin.comptes.filtres.statistiques.actives")
      expect(Capybara.string(response.body)).to have_css("label", exact_text: libelle)
      expect(response.body).to match(/value="actives"[^>]*checked/)
    end

    it "ne calcule aucune statistique tant que le superadmin n'en choisit pas" do
      expect(Structures::StatutsActivite).not_to receive(:new)

      get admin_comptes_path

      expect(response).to have_http_status(:ok)
    end

    it "affiche la statistique choisie en tag, retirée avec la réinitialisation" do
      get admin_comptes_path(scope: "actives")

      libelle = I18n.t("admin.comptes.filtres.tags.statistiques",
                       valeur: I18n.t("admin.comptes.filtres.statistiques.actives"))
      page = Capybara.string(response.body)
      expect(page.find("a.fr-tag--dismiss", text: libelle)[:href]).not_to include("scope=")
      reinitialiser = page.find_link(I18n.t("admin.filtres_liste.reinitialiser"))
      expect(reinitialiser[:href]).not_to include("scope=")
    end

    it "ne calcule qu'une fois l'activité des structures pour les statistiques" do
      requetes = []
      abonnement = ActiveSupport::Notifications.subscribe("sql.active_record") do |*, donnees|
        requetes << donnees[:sql] if donnees[:sql].include?("COUNT(evaluations.id)")
      end

      get admin_comptes_path(scope: "actives")

      expect(requetes.size).to eq 1
    ensure
      ActiveSupport::Notifications.unsubscribe(abonnement)
    end
  end
end

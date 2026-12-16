require "rails_helper"

describe FiltresListe::MessageAucunResultat do
  describe ".pour" do
    subject(:message) do
      described_class.pour(
        FiltresListe::FiltresActifs.new(
          q, cles_tags: "admin.actualites.filtres.tags", definitions: [
            { type: :recherche, cle: "titre_ou_contenu_contient", tag: :recherche },
            { type: :date, cle: "created_at_gteq", tag: :depuis }
          ]
        ).filtres
      )
    end

    let(:cles) { "admin.filtres_liste.aucun_resultat" }

    context "sans recherche ni filtre" do
      let(:q) { nil }

      it "laisse le tableau afficher son message générique" do
        expect(message).to be_nil
      end
    end

    context "avec une recherche seule" do
      let(:q) { { "titre_ou_contenu_contient" => "dupont" } }

      it "rappelle la saisie" do
        expect(message).to eq I18n.t("#{cles}.recherche", recherche: "dupont")
      end
    end

    context "avec une recherche et un filtre" do
      let(:q) { { "titre_ou_contenu_contient" => "dupont", "created_at_gteq" => "2026-01-15" } }

      it "rappelle la saisie et les filtres sélectionnés" do
        expect(message).to eq I18n.t("#{cles}.recherche_et_filtres", recherche: "dupont")
      end
    end

    context "avec un filtre sans recherche" do
      let(:q) { { "created_at_gteq" => "2026-01-15" } }

      it "renvoie aux filtres sélectionnés" do
        expect(message).to eq I18n.t("#{cles}.filtres")
      end
    end

    context "avec une statistique choisie, sans recherche" do
      subject(:message) do
        described_class.pour(
          FiltresListe::FiltresActifs.new(
            nil, cles_tags: "admin.actualites.filtres.tags", definitions: [],
                 statistique: "actives", traduction_statistiques: "admin.statistiques"
          ).filtres
        )
      end

      it "compte la statistique comme un filtre" do
        expect(message).to eq I18n.t("#{cles}.filtres")
      end
    end
  end
end

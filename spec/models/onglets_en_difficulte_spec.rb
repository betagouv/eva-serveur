require "rails_helper"

describe OngletsEnDifficulte do
  subject(:onglets) do
    described_class.new(scope_en_difficulte: "en_difficulte",
                        traductions: "admin.beneficiaires.onglets",
                        cle_nombre: "nombre_beneficiaires",
                        scope_courant: scope_courant,
                        nombre: ->(scope) { { "all" => 156, "en_difficulte" => 0 }.fetch(scope) },
                        url: ->(scope) { { scope: scope } }).onglets
  end

  let(:scope_courant) { "all" }
  let(:tous) { onglets.first }
  let(:en_difficulte) { onglets.last }

  context "quand l'onglet Tous les bénéficiaires est courant" do
    it "le place en premier, ouvert, sans pastille" do
      expect(tous[:libelle]).to eq I18n.t("admin.beneficiaires.onglets.tous")
      expect(tous[:actif]).to be(true)
      expect(tous[:pastille]).to be_nil
    end

    it "signale les bénéficiaires en difficulté par la pastille d'alerte" do
      expect(en_difficulte[:libelle]).to eq I18n.t("admin.beneficiaires.onglets.en_difficulte")
      expect(en_difficulte[:actif]).to be(false)
      expect(en_difficulte[:pastille]).to eq "alerte"
    end

    it "compte les éléments de chaque onglet, même à 0, avec leur unité" do
      expect(tous[:nombre]).to eq 156
      expect(tous[:libelle_nombre])
        .to eq I18n.t("admin.beneficiaires.onglets.nombre_beneficiaires", count: 156)
      expect(en_difficulte[:nombre]).to eq 0
      expect(en_difficulte[:libelle_nombre])
        .to eq I18n.t("admin.beneficiaires.onglets.nombre_beneficiaires", count: 0)
    end

    it "garde l'onglet par défaut hors de l'URL" do
      expect(tous[:url]).to eq({ scope: nil })
      expect(en_difficulte[:url]).to eq({ scope: "en_difficulte" })
    end
  end

  context "quand l'onglet Bénéficiaires en difficulté est courant" do
    let(:scope_courant) { "en_difficulte" }

    it "ouvre l'onglet Bénéficiaires en difficulté" do
      expect(tous[:actif]).to be(false)
      expect(en_difficulte[:actif]).to be(true)
    end
  end
end

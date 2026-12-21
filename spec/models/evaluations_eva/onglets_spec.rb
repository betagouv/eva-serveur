require "rails_helper"

describe EvaluationsEva::Onglets do
  subject(:onglets) do
    described_class.new(scope_courant: scope_courant,
                        nombres: { "all" => 156, "illettrisme_potentiel" => 0 },
                        url: ->(scope) { { scope: scope } }).onglets
  end

  let(:scope_courant) { "all" }
  let(:tous) { onglets.first }
  let(:en_difficulte) { onglets.last }

  context "quand l'onglet Tous les bénéficiaires est courant" do
    it "le place en premier, ouvert, sans pastille" do
      expect(tous[:libelle]).to eq I18n.t("admin.evaluations_eva.onglets.tous")
      expect(tous[:actif]).to be(true)
      expect(tous[:pastille]).to be_nil
    end

    it "signale les bénéficiaires en difficulté par la pastille d'alerte" do
      expect(en_difficulte[:libelle]).to eq I18n.t("admin.evaluations_eva.onglets.en_difficulte")
      expect(en_difficulte[:actif]).to be(false)
      expect(en_difficulte[:pastille]).to eq "alerte"
    end

    it "compte les évaluations de chaque onglet, même à 0, avec leur unité" do
      expect(tous[:nombre]).to eq 156
      expect(tous[:libelle_nombre])
        .to eq I18n.t("admin.evaluations_eva.onglets.nombre_evaluations", count: 156)
      expect(en_difficulte[:nombre]).to eq 0
      expect(en_difficulte[:libelle_nombre])
        .to eq I18n.t("admin.evaluations_eva.onglets.nombre_evaluations", count: 0)
    end

    it "garde l'onglet par défaut hors de l'URL" do
      expect(tous[:url]).to eq({ scope: nil })
      expect(en_difficulte[:url]).to eq({ scope: "illettrisme_potentiel" })
    end
  end

  context "quand l'onglet Bénéficiaires en difficulté est courant" do
    let(:scope_courant) { "illettrisme_potentiel" }

    it "ouvre l'onglet Bénéficiaires en difficulté" do
      expect(tous[:actif]).to be(false)
      expect(en_difficulte[:actif]).to be(true)
    end
  end
end

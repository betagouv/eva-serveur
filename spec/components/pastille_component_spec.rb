require "rails_helper"

describe PastilleComponent, type: :component do
  context "quand la pastille a une info-bulle" do
    subject(:component) do
      described_class.new(couleur: "alerte", tooltip_content: "Difficultés en compétences de base")
    end

    it "sert de déclencheur à l'info-bulle qui porte le texte" do
      render_inline(component)

      expect(page).to have_css("[aria-describedby] .ellipse--alerte")
      expect(page).to have_css(".fr-tooltip", text: "Difficultés en compétences de base",
                                              visible: :all)
    end
  end

  context "quand la pastille n'a pas d'info-bulle" do
    subject(:component) { described_class.new(couleur: "alerte", etiquette: "5") }

    it "affiche la pastille suivie de son étiquette" do
      render_inline(component)

      expect(page).to have_css("span.ellipse--alerte")
      expect(page).to have_text("5")
      expect(page).to have_no_css(".fr-tooltip", visible: :all)
    end
  end
end

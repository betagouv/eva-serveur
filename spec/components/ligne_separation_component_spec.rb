require "rails_helper"

describe LigneSeparationComponent, type: :component do
  context "par défaut" do
    before { render_inline(described_class.new) }

    it "affiche un seul trait, sans texte" do
      expect(page).to have_css(".ligne-separation > .ligne-separation__trait", count: 1)
      expect(page).to have_no_css(".ligne-separation__texte")
    end
  end

  context "avec « ou »" do
    before { render_inline(described_class.new(ou: true)) }

    it "affiche « ou » entre deux traits" do
      expect(page).to have_css(".ligne-separation__trait + .ligne-separation__texte " \
                               "+ .ligne-separation__trait")
      expect(page).to have_css("p.ligne-separation__texte",
                               exact_text: I18n.t("ligne_separation.ou"))
    end
  end
end

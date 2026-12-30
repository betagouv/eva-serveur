require "rails_helper"

describe FooterComponent, type: :component do
  before { render_inline(described_class.new) }

  it "titre les catégories de liens et les partenaires en h2" do
    expect(page).to have_css("h2.fr-footer__top-cat", count: 4)
    expect(page).to have_css("h2.fr-footer__partners-title", text: I18n.t("footer.partners.titre"))
  end
end

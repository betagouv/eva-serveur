require "rails_helper"

describe TexteTronqueComponent, type: :component do
  def id_info_bulle
    page.find("span.fr-tooltip.fr-placement[role='tooltip']", visible: :all)[:id]
  end

  it "affiche le texte complet dans une info-bulle DSFR" do
    render_inline(described_class.new(texte: "Campagne au libellé très long"))

    expect(page).to have_css(".fr-tooltip", text: "Campagne au libellé très long", visible: :all)
  end

  it "relie le texte à l'info-bulle, sans arrêt clavier tant qu'il n'est pas tronqué" do
    render_inline(described_class.new(texte: "Structure"))

    expect(page).to have_css("span.texte-tronque[aria-describedby='#{id_info_bulle}']",
text: "Structure")
    expect(page).to have_no_css("[tabindex]")
  end

  it "relie le lien à l'info-bulle sans ajouter d'arrêt clavier" do
    render_inline(described_class.new(texte: "Amiens", lien: "/admin/campagnes/1"))

    lien = "a.texte-tronque[href='/admin/campagnes/1'][aria-describedby='#{id_info_bulle}']"
    expect(page).to have_css(lien, text: "Amiens")
    expect(page).to have_no_css("[tabindex]")
  end

  it "tronque sur plusieurs lignes à la demande" do
    render_inline(described_class.new(texte: "Structure", lignes: 2))

    expect(page).to have_css(".texte-tronque.texte-tronque--2-lignes")
  end
end

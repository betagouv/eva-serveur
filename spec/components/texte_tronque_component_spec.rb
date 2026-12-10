require "rails_helper"

describe TexteTronqueComponent, type: :component do
  def id_info_bulle
    page.find("span.fr-tooltip.fr-placement[role='tooltip']", visible: :all)[:id]
  end

  it "affiche le texte complet dans une info-bulle DSFR" do
    render_inline(described_class.new(texte: "Campagne au libellé très long"))

    expect(page).to have_css(".fr-tooltip", text: "Campagne au libellé très long", visible: :all)
  end

  it "ne relie l'info-bulle ni n'ajoute d'arrêt clavier tant que le texte n'est pas tronqué" do
    render_inline(described_class.new(texte: "Structure"))

    texte = "span.texte-tronque[data-info-bulle='#{id_info_bulle}']"
    expect(page).to have_css(texte, text: "Structure")
    expect(page).to have_no_css("[tabindex], [aria-describedby]")
  end

  it "désigne l'info-bulle du lien sans ajouter d'arrêt clavier" do
    render_inline(described_class.new(texte: "Amiens", lien: "/admin/campagnes/1"))

    lien = "a.texte-tronque[href='/admin/campagnes/1'][data-info-bulle='#{id_info_bulle}']"
    expect(page).to have_css(lien, text: "Amiens")
    expect(page).to have_no_css("[tabindex], [aria-describedby]")
  end

  it "tronque sur plusieurs lignes à la demande" do
    render_inline(described_class.new(texte: "Structure", lignes: 2))

    expect(page).to have_css(".texte-tronque.texte-tronque--2-lignes")
  end
end

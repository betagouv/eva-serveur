require "rails_helper"

describe BarreRechercheComponent, type: :component do
  let(:valeur) { nil }

  before do
    render_inline(described_class.new(champ: "q[nom_ou_code_contient]", valeur: valeur,
                                      libelle: "Rechercher un bénéficiaire",
                                      libelle_bouton: "Lancer la recherche"))
  end

  it "rend une barre de recherche DSFR" do
    expect(page).to have_css("div.fr-search-bar[role='search']")
  end

  it "relie le libellé au champ de recherche" do
    expect(page).to have_css("label.fr-label[for='q_nom_ou_code_contient']",
                             text: "Rechercher un bénéficiaire")
    expect(page).to have_css("input.fr-input[type='search'][id='q_nom_ou_code_contient']" \
                             "[name='q[nom_ou_code_contient]']" \
                             "[placeholder='Rechercher un bénéficiaire']")
  end

  it "relie le champ à son groupe de messages annoncé aux lecteurs d'écran" do
    expect(page).to have_css("input[aria-describedby='q_nom_ou_code_contient-messages']")
    expect(page).to have_css("div.fr-messages-group#q_nom_ou_code_contient-messages" \
                             "[aria-live='polite']")
  end

  it "soumet le formulaire avec un bouton DSFR portant son libellé" do
    expect(page).to have_css("button.fr-btn[type='submit']" \
                             "[title='Lancer la recherche']:not([name])",
                             exact_text: "Lancer la recherche")
    expect(page).to have_no_css("button.fr-btn .fr-sr-only")
  end

  it "est en variante moyenne par défaut" do
    expect(page).to have_no_css(".fr-search-bar--lg")
  end

  context "quand la barre est en variante grande" do
    before do
      render_inline(described_class.new(champ: "q[nom_ou_code_contient]", variant: :lg,
                                        libelle: "Rechercher", libelle_bouton: "Rechercher"))
    end

    it "applique la variante DSFR lg" do
      expect(page).to have_css("div.fr-search-bar.fr-search-bar--lg")
    end
  end

  context "quand une recherche est en cours" do
    let(:valeur) { "Dupont" }

    it "pré-remplit le champ avec le texte recherché" do
      expect(page).to have_field("q[nom_ou_code_contient]", with: "Dupont")
    end
  end
end

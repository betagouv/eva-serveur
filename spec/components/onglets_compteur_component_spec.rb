require "rails_helper"

describe OngletsCompteurComponent, type: :component do
  before do
    composant = described_class.new(id: "evaluations-onglets", libelle: "Bénéficiaires")
    render_inline(composant) do |onglets|
      onglets.with_onglet(libelle: "Tous les bénéficiaires", url: "/admin/evaluations_eva",
                          nombre: 156, description_nombre: "156 évaluations", courant: true)
      onglets.with_onglet(libelle: "Bénéficiaires en difficulté",
                          url: "/admin/evaluations_eva?scope=illettrisme_potentiel",
                          nombre: 0, description_nombre: "0 évaluation", pastille: "alerte")
      "Tableau"
    end
  end

  it "groupe les onglets dans une liste d'onglets nommée" do
    expect(page).to have_css("ul.onglets-compteur[role='tablist'][aria-label='Bénéficiaires']" \
                             " > li[role='presentation'] > a[role='tab']", count: 2)
  end

  it "rend chaque onglet comme un lien vers sa liste" do
    expect(page).to have_link("Tous les bénéficiaires", href: "/admin/evaluations_eva")
    expect(page).to have_link("Bénéficiaires en difficulté",
                              href: "/admin/evaluations_eva?scope=illettrisme_potentiel")
  end

  it "charge la liste sans recharger la page" do
    expect(page).to have_css("a[role='tab'][data-filtres-liste-lien]", count: 2)
  end

  it "signale l'onglet courant et ne laisse que lui dans l'ordre de tabulation" do
    courant = page.find("a[role='tab']", text: "Tous les bénéficiaires")
    autre = page.find("a[role='tab']", text: "Bénéficiaires en difficulté")

    expect(courant["aria-selected"]).to eq "true"
    expect(courant["tabindex"]).to eq "0"
    expect(courant[:class]).to include "onglets-compteur__onglet--courant"
    expect(autre["aria-selected"]).to eq "false"
    expect(autre["tabindex"]).to eq "-1"
  end

  it "affiche le compteur dans un tag DSFR et l'annonce avec son unité" do
    onglet = page.find("a[role='tab']", text: "Bénéficiaires en difficulté")

    expect(onglet).to have_css(".fr-tag.fr-tag--sm[aria-hidden='true']", text: "0")
    expect(onglet).to have_css(".fr-sr-only", text: "0 évaluation")
  end

  it "affiche la pastille décorative demandée" do
    expect(page.find("a[role='tab']", text: "Bénéficiaires en difficulté"))
      .to have_css("[aria-hidden='true'] .ellipse--alerte", visible: :all)
    expect(page.find("a[role='tab']", text: "Tous les bénéficiaires")).to have_no_css(".ellipse")
  end

  it "relie les onglets au panneau qui contient la liste" do
    expect(page).to have_css("a#evaluations-onglets-onglet-1" \
                             "[aria-controls='evaluations-onglets-panneau']")
    expect(page).to have_css("div#evaluations-onglets-panneau[role='tabpanel']" \
                             "[aria-labelledby='evaluations-onglets-onglet-1']", text: "Tableau")
  end
end

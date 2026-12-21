require "rails_helper"

describe OngletsListeComponent, type: :component do
  subject(:component) { described_class.new(libelle: "Filtrer les évaluations") }

  context "quand la liste a deux onglets dont le premier est courant" do
    before do
      component.with_onglet(libelle: "Tous", nombre: 156, libelle_nombre: "156 évaluations",
                            url: "/liste", actif: true, data: { filtres_liste_lien: true })
      component.with_onglet(libelle: "En difficulté", nombre: 0, libelle_nombre: "0 évaluation",
                            url: "/liste?scope=difficulte", pastille: "alerte")
      render_inline(component)
    end

    it "regroupe les onglets dans une navigation nommée" do
      expect(page).to have_css("nav[aria-label='Filtrer les évaluations'] li", count: 2)
    end

    it "ajoute au lien les attributs data choisis par la page" do
      expect(page).to have_css("a[href='/liste'][data-filtres-liste-lien]")
      expect(page).to have_no_css("a[href='/liste?scope=difficulte'][data-filtres-liste-lien]")
    end

    it "annonce l'onglet courant" do
      expect(page).to have_css("a[href='/liste'][aria-current='page']", text: "Tous")
      expect(page).to have_no_css("a[href='/liste?scope=difficulte'][aria-current]")
    end

    it "affiche le compteur, même à 0, et l'annonce avec son unité" do
      expect(page).to have_css(".fr-tag.fr-tag--sm[aria-hidden='true']", text: "0")
      expect(page).to have_css(".fr-sr-only", text: "0 évaluation")
    end

    it "affiche la pastille de l'onglet qui en a une" do
      expect(page).to have_css("a[href='/liste?scope=difficulte'] .ellipse--alerte")
      expect(page).to have_no_css("a[href='/liste'] .ellipse")
    end
  end
end

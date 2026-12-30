require "rails_helper"

describe BlocActualitesComponent, type: :component do
  let(:image) { Rack::Test::UploadedFile.new(Rails.root.join("spec/support/programme_tele.png")) }
  let(:routes) { Rails.application.routes.url_helpers }

  context "quand cinq actualités sont publiées" do
    let!(:actualites) do
      (1..5).map do |rang|
        create :actualite, titre: "Actualité #{rang}", categorie: "blog",
                           created_at: rang.days.ago, illustration: image
      end
    end

    before { render_inline(described_class.new(actualites: Actualite.order(created_at: :desc))) }

    it "met la dernière actualité publiée à la une dans une grande carte" do
      carte = page.find(".fr-card--horizontal")
      expect(carte).to have_link("Actualité 1", href: routes.admin_actualite_path(actualites.first))
    end

    it "titre le bloc en h2 et chaque carte en h3" do
      expect(page).to have_css("h2", text: I18n.t("components.bloc_actualites.titre"), count: 1)
      expect(page).to have_css("h3.fr-card__title", count: 4)
    end

    it "affiche les trois suivantes en cartes verticales" do
      titres = page.all(".fr-card:not(.fr-card--horizontal) .fr-card__title")
                   .map { |titre| titre.text.strip }
      expect(titres).to eq([ "Actualité 2", "Actualité 3", "Actualité 4" ])
    end

    it "n'affiche pas la cinquième" do
      expect(page).to have_no_content("Actualité 5")
    end

    it "affiche l'image" do
      expect(page.find(".fr-card--horizontal")).to have_css(".fr-card__img img")
    end

    it "affiche la catégorie de l'actualité" do
      expect(page.find(".fr-card--horizontal"))
        .to have_css(".fr-badge", text: I18n.t("activerecord.attributes.actualite.categories.blog"))
    end

    it "affiche la date sans l'heure" do
      expect(page.find(".fr-card--horizontal"))
        .to have_css(".fr-card__detail",
                     text: I18n.l(actualites.first.created_at, format: :sans_heure))
    end

    it "mène à la page Actualités" do
      lien = page.find_link(I18n.t("components.bloc_actualites.voir_toutes"))
      expect(lien[:href]).to eq(routes.admin_actualites_path)
    end
  end

  context "quand une actualité n'a pas d'image" do
    let(:actualite) { create :actualite, titre: "Sans image" }

    before { render_inline(described_class.new(actualites: [ actualite ])) }

    it "affiche la carte sans zone d'image" do
      expect(page.find(".fr-card--horizontal")).to have_no_css(".fr-card__header")
    end
  end

  context "quand aucune actualité n'est publiée" do
    before { render_inline(described_class.new(actualites: Actualite.none)) }

    it "n'affiche pas le bloc" do
      expect(page).to have_no_css(".bloc-actualites")
    end
  end
end

require "rails_helper"

describe FiltresListeComponent, type: :component do
  let(:q) { {} }
  let(:parametres) { {} }
  let(:filtres_actifs) { [] }
  let(:recherche) do
    { champ: "libelle_ou_code_contient", libelle: "Rechercher une campagne",
      libelle_bouton: "Lancer la recherche" }
  end

  before do
    render_inline(described_class.new(id: "campagnes-filtres", url: "/admin/campagnes", q: q,
                                      recherche: recherche, parametres: parametres,
                                      filtres_actifs: filtres_actifs)) do |composant|
      composant.with_filtre_recherche(libelle: "Compte", menu: "filtre-compte",
                                      champ: "compte_id_eq", affichage: "display_name",
                                      libelle_champ: "Rechercher un compte",
                                      url: "/admin/comptes.json",
                                      recherche_dans: "email_or_nom_or_prenom", ordre: "email_asc")
      composant.with_filtre_cases(libelle: "Suivi", menu: "filtre-suivi", champ: "statut_suivi_in",
                                  options: [ [ "À renseigner", "a_renseigner" ],
                                             [ "Reporté", "reporte" ] ])
      composant.with_filtre_periode(libelle: "Période", libelle_depuis: "Depuis",
                                    libelle_avant: "Jusqu'à")
      composant.with_filtre_rapide(nom: "scope", valeur: "illettrisme_potentiel",
                                   libelle: "Illettrisme potentiel", coche: true,
                                   pastille: "alerte")
    end
  end

  it "rend un formulaire GET vers la liste, branché sur l'actualisation sans rechargement" do
    expect(page).to have_css("div#campagnes-filtres.filtres-liste[data-filtres-liste-conteneur]")
    expect(page).to have_css("form.filtres-liste__barre[method='get'][action='/admin/campagnes']" \
                             "[data-filtres-liste]")
  end

  it "place la barre de recherche sur le champ de recherche de la liste" do
    expect(page).to have_css(".filtres-liste__recherche input[type='search']" \
                             "[name='q[libelle_ou_code_contient]']")
  end

  it "rend les filtres dans l'ordre où ils sont déclarés" do
    boutons = page.all("form .filtres-liste__filtre button[aria-controls]")
    menus = boutons.map { it["aria-controls"] }
    expect(menus).to eq(%w[filtre-compte filtre-suivi filtre-periode])
  end

  it "rend un filtre recherche avec son champ caché et les données de l'autocomplétion" do
    filtre = page.find("[data-filtre-recherche='filtre-compte-recherche']")
    expect(filtre["data-url"]).to eq("/admin/comptes.json")
    expect(filtre["data-champs"]).to eq("email_or_nom_or_prenom")
    expect(filtre["data-ordre"]).to eq("email_asc")
    expect(filtre["data-affichage"]).to eq("display_name")
    expect(filtre).to have_css("input[type='hidden'][name='q[compte_id_eq]']", visible: :all)
  end

  it "rend un filtre à cases avec une case par option" do
    expect(page).to have_css("#filtre-suivi input[type='checkbox'][name='q[statut_suivi_in][]']" \
                             "[value='a_renseigner']#filtre-suivi-a_renseigner", visible: :all)
    expect(page).to have_css("label[for='filtre-suivi-reporte']", text: "Reporté", visible: :all)
  end

  it "rend un filtre période avec les deux bornes de date de création" do
    expect(page).to have_css("#filtre-periode input[type='date'][name='q[created_at_gteq]']",
                             visible: :all)
    expect(page).to have_css("#filtre-periode input[type='date'][name='q[created_at_lteq]']",
                             visible: :all)
  end

  it "rend un filtre rapide sous les tags, rattaché au formulaire des filtres" do
    expect(page).to have_css("#campagnes-filtres form#campagnes-filtres-formulaire")
    expect(page).to have_css("[data-filtres-liste-zone='actifs'] + .fr-checkbox-group " \
                             "input[type='checkbox'][name='scope'][value='illettrisme_potentiel']" \
                             "[form='campagnes-filtres-formulaire']")
    expect(page.find("input[name='scope']").checked?).to be(true)
  end

  it "affiche le libellé du filtre rapide avec sa pastille" do
    case_a_cocher = page.find("input[name='scope']")
    libelle = page.find("label[for='#{case_a_cocher[:id]}']", text: "Illettrisme potentiel")
    expect(libelle).to have_css(".filtres-liste__pastille")
  end

  it "n'affiche pas de tags quand aucun filtre n'est actif" do
    expect(page).to have_css("[data-filtres-liste-zone='actifs']")
    expect(page).to have_no_css(".filtres-liste__actifs")
  end

  context "quand des filtres sont appliqués" do
    let(:q) do
      { "libelle_ou_code_contient" => "Paris", "statut_suivi_in" => [ "reporte" ],
        "created_at_gteq" => "2025-01-01" }
    end

    it "pré-remplit chaque champ avec la valeur appliquée" do
      expect(page).to have_field("q[libelle_ou_code_contient]", with: "Paris")
      expect(page.find("#filtre-suivi-reporte", visible: :all).checked?).to be(true)
      expect(page.find("#filtre-suivi-a_renseigner", visible: :all).checked?).to be(false)
      expect(page.find("#q_created_at_gteq", visible: :all).value).to eq("2025-01-01")
    end
  end

  context "quand la liste n'a pas de barre de recherche" do
    before do
      render_inline(described_class.new(id: "liste", url: "/admin/campagnes")) do |composant|
        composant.with_filtre_periode(libelle: "Période", libelle_depuis: "Depuis",
                                      libelle_avant: "Jusqu'à")
      end
    end

    it "n'affiche que les filtres" do
      expect(page).to have_no_css(".filtres-liste__recherche")
      expect(page).to have_css("form .filtres-liste__filtre #filtre-periode", visible: :all)
    end
  end

  context "quand un filtre recherche a une sélection" do
    let(:q) { { "compte_id_eq" => "2" } }

    before do
      render_inline(described_class.new(id: "liste", url: "/admin/campagnes", q: q,
                                        recherche: recherche)) do |composant|
        composant.with_filtre_recherche(libelle: "Type", menu: "filtre-type", champ: "compte_id_eq",
                                        affichage: "libelle", libelle_champ: "Rechercher un type",
                                        options: [ { id: 1, libelle: "Mission locale" },
                                                   { id: 2, libelle: "France Travail" } ])
      end
    end

    it "affiche le libellé de l'option choisie et garde son identifiant" do
      filtre = page.find("[data-filtre-recherche='filtre-type-recherche']")
      expect(filtre["data-libelle"]).to eq("France Travail")
      expect(filtre.find("input[type='hidden']", visible: :all).value).to eq("2")
    end
  end

  context "quand des paramètres de la liste doivent être conservés" do
    let(:parametres) { { order: "libelle_asc" } }
    let(:filtres_actifs) do
      [ FiltresListe::FiltresActifs::Filtre.new("Recherche : Paris", {}) ]
    end

    it "les soumet avec le formulaire" do
      expect(page).to have_css("form input[type='hidden'][name='order'][value='libelle_asc']",
                               visible: :all)
    end

    it "affiche un tag par filtre actif qui retire ce filtre en gardant les paramètres" do
      tag = page.find("a.fr-tag--dismiss[data-filtres-liste-lien]", text: "Recherche : Paris")
      expect(tag[:href]).to eq("/admin/campagnes?order=libelle_asc")
    end

    it "propose de réinitialiser les filtres" do
      expect(page).to have_link(I18n.t("admin.filtres_liste.reinitialiser"),
                                href: "/admin/campagnes?order=libelle_asc")
    end
  end
end

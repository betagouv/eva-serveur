require "rails_helper"

describe FiltresListeComponent, type: :component do
  let(:q) { {} }
  let(:parametres_conserves) { {} }
  let(:parametres_soumis) { {} }
  let(:filtres_actifs) { [] }
  let(:attribut_date) { :created_at }
  let(:filtre_recherche) do
    { libelle: "Compte", menu: "filtre-compte", champ: "compte_id_eq", affichage: "display_name",
      libelle_champ: "Rechercher un compte", url: "/admin/comptes.json",
      recherche_dans: "email_or_nom_or_prenom", ordre: "email_asc" }
  end
  let(:recherche) do
    { champ: "libelle_ou_code_contient", libelle: "Rechercher une campagne",
      libelle_bouton: "Lancer la recherche" }
  end

  before do
    render_inline(described_class.new(id: "campagnes-filtres", url: "/admin/campagnes", q: q,
                                      recherche: recherche,
                                      parametres_conserves: parametres_conserves,
                                      parametres_soumis: parametres_soumis,
                                      filtres_actifs: filtres_actifs)) do |composant|
      composant.with_filtre_recherche(**filtre_recherche)
      composant.with_filtre_cases_a_cocher(libelle: "Suivi", menu: "filtre-suivi",
                                           champ: "statut_suivi_in",
                                           options: [ [ "À renseigner", "a_renseigner" ],
                                                      [ "Reporté", "reporte" ] ])
      composant.with_filtre_periode(libelle: "Période", libelle_depuis: "Depuis",
                                    libelle_avant: "Jusqu'à", attribut_date: attribut_date)
      composant.with_filtre_boutons_radio(libelle: "Statistiques", menu: "filtre-statistiques",
                                          nom: "scope", choisie: "inactives",
                                          options: [ [ "Actives", "actives" ],
                                                     [ "Inactives", "inactives" ] ])
      composant.with_filtre_rapide(id: "filtre-illettrisme", nom: "scope",
                                   valeur: "illettrisme_potentiel",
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

  it "indique dans le filtre recherche le nombre de caractères à saisir" do
    expect(page).to have_css("label[for='filtre-compte-recherche'] .fr-hint-text",
                             text: I18n.t("admin.filtres_liste.aide_recherche"), visible: :all)
  end

  it "rend les filtres dans l'ordre où ils sont déclarés" do
    boutons = page.all("form .filtres-liste__filtre button[aria-controls]")
    menus = boutons.map { it["aria-controls"] }
    expect(menus).to eq(%w[filtre-compte filtre-suivi filtre-periode filtre-statistiques])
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
                             "[value='a_renseigner']#filtre-suivi-0", visible: :all)
    expect(page).to have_css("label[for='filtre-suivi-1']", text: "Reporté", visible: :all)
  end

  it "rend un filtre période avec les deux bornes de date de création" do
    expect(page).to have_css("#filtre-periode input[type='date'][name='q[created_at_gteq]']",
                             visible: :all)
    expect(page).to have_css("#filtre-periode input[type='date'][name='q[created_at_lteq]']",
                             visible: :all)
  end

  it "rend un filtre radio avec un bouton par option, hors des paramètres de recherche" do
    expect(page).to have_css("#filtre-statistiques input[type='radio'][name='scope']" \
                             "[value='actives']#filtre-statistiques-0", visible: :all)
    expect(page).to have_css("label[for='filtre-statistiques-1']", text: "Inactives",
                                                                           visible: :all)
  end

  it "coche l'option choisie du filtre radio" do
    expect(page.find("#filtre-statistiques-1", visible: :all).checked?).to be(true)
    expect(page.find("#filtre-statistiques-0", visible: :all).checked?).to be(false)
  end

  it "rend un filtre rapide sous les tags, rattaché au formulaire des filtres" do
    expect(page).to have_css("#campagnes-filtres form#campagnes-filtres-formulaire")
    expect(page).to have_css("[data-filtres-liste-zone='actifs'] + .fr-checkbox-group " \
                             "input[type='checkbox'][name='scope'][value='illettrisme_potentiel']" \
                             "[form='campagnes-filtres-formulaire']")
    expect(page.find("input#filtre-illettrisme[type='checkbox']").checked?).to be(true)
  end

  it "affiche le libellé du filtre rapide avec sa pastille" do
    libelle = page.find("label[for='filtre-illettrisme']", text: "Illettrisme potentiel")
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
      expect(page.find("#filtre-suivi-1", visible: :all).checked?).to be(true)
      expect(page.find("#filtre-suivi-0", visible: :all).checked?).to be(false)
      expect(page.find("#q_created_at_gteq", visible: :all).value).to eq("2025-01-01")
    end
  end

  context "quand q vient directement des paramètres de la requête" do
    let(:q) { ActionController::Parameters.new("libelle_ou_code_contient" => "Paris") }

    it "pré-remplit les champs sans exiger de paramètres autorisés" do
      expect(page).to have_field("q[libelle_ou_code_contient]", with: "Paris")
    end
  end

  context "quand le filtre période porte sur une autre date que la création" do
    let(:attribut_date) { :debutee_le }
    let(:q) { { "debutee_le_gteq" => "2025-01-01" } }

    it "filtre sur les deux bornes de cette date" do
      expect(page.find("#q_debutee_le_gteq", visible: :all).value).to eq("2025-01-01")
      expect(page).to have_css("#filtre-periode input[type='date'][name='q[debutee_le_lteq]']",
                               visible: :all)
      expect(page).to have_no_css("input[name='q[created_at_gteq]']", visible: :all)
    end
  end

  context "quand la liste n'a pas de barre de recherche" do
    let(:recherche) { nil }

    it "n'affiche que les filtres" do
      expect(page).to have_no_css(".filtres-liste__recherche")
      expect(page).to have_css("form .filtres-liste__filtre #filtre-periode", visible: :all)
    end
  end

  context "quand un filtre recherche a une sélection" do
    let(:q) { { "compte_id_eq" => "2" } }
    let(:filtre_recherche) do
      { libelle: "Type", menu: "filtre-type", champ: "compte_id_eq", affichage: "libelle",
        libelle_champ: "Rechercher un type",
        options: [ { id: 1, libelle: "Mission locale" }, { id: 2, libelle: "France Travail" } ] }
    end

    it "affiche le libellé de l'option choisie et garde son identifiant" do
      filtre = page.find("[data-filtre-recherche='filtre-type-recherche']")
      expect(filtre["data-libelle"]).to eq("France Travail")
      expect(filtre.find("input[type='hidden']", visible: :all).value).to eq("2")
    end
  end

  context "quand des paramètres de la liste doivent être conservés" do
    let(:parametres_conserves) { { order: "libelle_asc" } }
    let(:parametres_soumis) { { order: "libelle_asc" } }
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

    it "annonce aux lecteurs d'écran que le tag retire le filtre" do
      tag = page.find("a.fr-tag--dismiss", text: "Recherche : Paris")
      expect(tag["aria-label"]).to eq(I18n.t("admin.filtres_liste.retirer",
                                             libelle: "Recherche : Paris"))
    end

    it "propose de réinitialiser les filtres" do
      expect(page).to have_link(I18n.t("admin.filtres_liste.reinitialiser"),
                                href: "/admin/campagnes?order=libelle_asc")
    end
  end

  context "quand seuls certains paramètres de la liste sont soumis par le formulaire" do
    let(:parametres_conserves) { { order: "libelle_asc", scope: "actives" } }
    let(:parametres_soumis) { { order: "libelle_asc" } }
    let(:filtres_actifs) do
      [ FiltresListe::FiltresActifs::Filtre.new("Recherche : Paris", {}) ]
    end

    it "ne met en champ caché que ces paramètres" do
      expect(page).to have_css("form input[type='hidden'][name='order'][value='libelle_asc']",
                               visible: :all)
      expect(page).to have_no_css("input[type='hidden'][name='scope']", visible: :all)
    end

    it "garde tous les paramètres de la liste dans les tags" do
      tag = page.find("a.fr-tag--dismiss[data-filtres-liste-lien]", text: "Recherche : Paris")
      expect(tag[:href]).to eq("/admin/campagnes?order=libelle_asc&scope=actives")
    end
  end

  context "quand un filtre actif retire un paramètre de la liste" do
    let(:parametres_conserves) { { order: "libelle_asc", scope: "inactives" } }
    let(:parametres_soumis) { { order: "libelle_asc" } }
    let(:filtres_actifs) do
      [ FiltresListe::FiltresActifs::Filtre.new("Statistiques : Inactives", {}, [ "scope" ]) ]
    end

    it "retire ce paramètre avec son tag" do
      tag = page.find("a.fr-tag--dismiss", text: "Statistiques : Inactives")
      expect(tag[:href]).to eq("/admin/campagnes?order=libelle_asc")
    end

    it "retire ce paramètre en réinitialisant les filtres" do
      expect(page).to have_link(I18n.t("admin.filtres_liste.reinitialiser"),
                                href: "/admin/campagnes?order=libelle_asc")
    end
  end
end

/**
 * @jest-environment jsdom
 */

const { init } = require("../../app/assets/javascripts/filtres_liste.js");

let soumissions;
let pageRecue;
let optionsAutocomplete;

function formulaire() {
  return document.querySelector("[data-filtres-liste]");
}

function parametresDemandes() {
  const appel = global.fetch.mock.calls.find((a) => a[1]?.headers?.Accept === "text/html");
  return new URL(appel[0], "http://localhost").searchParams;
}

function attendLesPromesses() {
  return new Promise((resolve) => setTimeout(resolve, 0));
}

function change(selecteur) {
  document.querySelector(selecteur).dispatchEvent(new Event("change", { bubbles: true }));
}

beforeEach(() => {
  soumissions = [];
  pageRecue = "";
  window.history.replaceState(null, "", "/admin/beneficiaires");
  optionsAutocomplete = {};
  global.I18n = { t: (cle) => cle };
  global.initialiseAutocomplete = (options) => { optionsAutocomplete[options.id] = options; };
  global.fetch = jest.fn(() => Promise.resolve({
    json: () => Promise.resolve([ { id: 7, libelle: "Parcours complet", code: "PC" } ]),
    text: () => Promise.resolve(pageRecue)
  }));
  document.body.innerHTML = `
    <div data-filtres-liste-conteneur>
    <form data-filtres-liste action="/admin/beneficiaires">
      <input type="search" name="q[nom_ou_code_contient]" value="" />
      <div data-filtre-recherche="filtre-campagne-recherche" data-url="/admin/campagnes.json"
           data-champs="libelle_or_code" data-ordre="libelle_asc" data-affichage="libelle"
           data-libelle="Ancienne">
        <div data-autocomplete></div>
        <input type="hidden" name="q[evaluations_campagne_id_eq]" value="" />
      </div>
      <button type="button" id="bouton-structure" aria-controls="filtre-structure">Structure</button>
      <div class="fr-collapse" id="filtre-structure">
      <div data-filtre-recherche="filtre-structure-recherche" data-url="/admin/structures.json"
           data-champs="nom_or_code_postal" data-ordre="lower_nom_asc" data-affichage="display_name"
           data-libelle="">
        <div data-autocomplete><input id="filtre-structure-recherche" /></div>
        <input type="hidden" name="q[evaluations_campagne_compte_structure_id_eq]" value="" />
      </div>
      </div>
      <div class="fr-collapse" id="filtre-type">
      <div data-filtre-recherche="filtre-type-recherche" data-affichage="libelle" data-libelle=""
           data-options='[{"id":"GRETA","libelle":"GRETA"},{"id":"ecole","libelle":"École de la 2e chance"},{"id":"mission_locale","libelle":"Mission locale"}]'>
        <div data-autocomplete><input id="filtre-type-recherche" /></div>
        <input type="hidden" name="q[type_structure_eq]" value="" />
      </div>
      </div>
      <input type="checkbox" name="q[statut_suivi_in][]" value="reporte" />
      <input type="date" name="q[created_at_gteq]" value="" />
      <button type="button" id="bouton-periode" aria-controls="filtre-periode">Période</button>
      <div class="fr-collapse" id="filtre-periode">
        <input type="date" id="q_debutee_le_gteq" name="q[debutee_le_gteq]" value="" />
        <input type="date" id="q_debutee_le_lteq" name="q[debutee_le_lteq]" value="" />
      </div>
      <input type="radio" name="statistiques" value="actives" />
    </form>
    <input type="checkbox" name="scope" value="illettrisme_potentiel" form="formulaire-filtres" />
    <div data-filtres-liste-zone="actifs"></div>
    </div>
    <div data-filtres-liste-zone="resultats"><p>Ancien tableau</p></div>
  `;
  formulaire().id = "formulaire-filtres";
  HTMLFormElement.prototype.requestSubmit = function() {
    const evenement = new Event("submit", { bubbles: true, cancelable: true });
    this.dispatchEvent(evenement);
    soumissions.push({ annulee: evenement.defaultPrevented });
  };
  init();
});

test("applique le filtre dès qu'un statut de suivi est coché", () => {
  document.querySelector("input[type=checkbox]").checked = true;
  change("input[type=checkbox]");

  expect(soumissions).toHaveLength(1);
  expect(parametresDemandes().getAll("q[statut_suivi_in][]")).toEqual([ "reporte" ]);
});

test("applique le filtre dès qu'une case rattachée au formulaire hors de celui-ci est cochée", () => {
  document.querySelector("input[name=scope]").checked = true;
  change("input[name=scope]");

  expect(soumissions).toHaveLength(1);
  expect(parametresDemandes().get("scope")).toEqual("illettrisme_potentiel");
});

test("applique le filtre dès qu'un bouton radio est choisi", () => {
  document.querySelector("input[type=radio]").checked = true;
  change("input[type=radio]");

  expect(parametresDemandes().get("statistiques")).toBe("actives");
});

test("applique le filtre dès qu'une date est choisie", () => {
  document.querySelector("input[type=date]").value = "2025-01-01";
  change("input[type=date]");

  expect(parametresDemandes().get("q[created_at_gteq]")).toBe("2025-01-01");
});

test("n'envoie pas les champs vides", () => {
  document.querySelector("input[type=date]").value = "2025-01-01";
  change("input[type=date]");

  expect(parametresDemandes().has("q[nom_ou_code_contient]")).toBe(false);
  expect(parametresDemandes().has("q[evaluations_campagne_id_eq]")).toBe(false);
  expect(document.querySelector("input[name='q[nom_ou_code_contient]']").disabled).toBe(false);
});

function campagne() { return optionsAutocomplete["filtre-campagne-recherche"]; }
function structure() { return optionsAutocomplete["filtre-structure-recherche"]; }

test("recherche à partir de 2 caractères, avec la valeur choisie par défaut", () => {
  expect(campagne().minLength).toBe(2);
  expect(campagne().defaultValue).toBe("Ancienne");
});

test("interroge la liste des campagnes par libellé ou code", async () => {
  const resultats = await new Promise((resolve) => campagne().source("parc", resolve));

  const url = decodeURIComponent(global.fetch.mock.calls[0][0]);
  expect(url).toContain("/admin/campagnes.json?");
  expect(url).toContain("q[libelle_or_code_i_cont]=parc");
  expect(url).toContain("order=libelle_asc");
  expect(campagne().templates.suggestion(resultats[0])).toBe("Parcours complet");
});

test("interroge la liste des structures par nom ou code postal", () => {
  structure().source("lyo", () => {});

  const url = decodeURIComponent(global.fetch.mock.calls[0][0]);
  expect(url).toContain("/admin/structures.json?");
  expect(url).toContain("q[nom_or_code_postal_i_cont]=lyo");
  expect(structure().templates.suggestion({ display_name: "Mission locale - 69001" }))
    .toBe("Mission locale - 69001");
});

test("applique la campagne choisie", () => {
  campagne().onConfirm({ id: 7, libelle: "Parcours complet" });

  expect(parametresDemandes().get("q[evaluations_campagne_id_eq]")).toBe("7");
});

test("applique la structure choisie, sans envoyer la campagne vide", () => {
  structure().onConfirm({ id: 3, display_name: "Mission locale" });

  expect(parametresDemandes().get("q[evaluations_campagne_compte_structure_id_eq]")).toBe("3");
  expect(parametresDemandes().has("q[evaluations_campagne_id_eq]")).toBe(false);
});

const PAGE_FILTREE = `
  <div data-filtres-liste-conteneur>
    <form data-filtres-liste action="/admin/beneficiaires">
      <input type="checkbox" name="q[statut_suivi_in][]" value="reporte" checked />
    </form>
    <div data-filtres-liste-zone="actifs">
      <a href="/admin/beneficiaires" data-filtres-liste-lien>Reporté</a>
    </div>
  </div>
  <div data-filtres-liste-zone="resultats"><p>Nouveau tableau</p></div>
`;

test("applique le filtre sans recharger la page", async () => {
  pageRecue = PAGE_FILTREE;
  const actualisations = jest.fn();
  document.addEventListener("resultats-actualises", actualisations);
  document.querySelector("input[type=checkbox]").checked = true;
  change("input[type=checkbox]");
  await attendLesPromesses();

  expect(soumissions[0].annulee).toBe(true);
  expect(document.querySelector("[data-filtres-liste-zone=resultats]").textContent).toContain("Nouveau tableau");
  expect(document.querySelector("[data-filtres-liste-zone=actifs]").textContent).toContain("Reporté");
  expect(window.location.search).toContain("statut_suivi_in");
  expect(actualisations).toHaveBeenCalled();
});

test("actualise les onglets placés au-dessus des filtres", async () => {
  document.body.insertAdjacentHTML("afterbegin", '<div data-filtres-liste-zone="onglets"><p>Anciens onglets</p></div>');
  pageRecue = PAGE_FILTREE + '<div data-filtres-liste-zone="onglets"><p>Nouveaux onglets</p></div>';
  formulaire().requestSubmit();
  await attendLesPromesses();

  expect(document.querySelector("[data-filtres-liste-zone=onglets]").textContent).toContain("Nouveaux onglets");
});

test("garde le formulaire en place pendant la saisie des filtres", async () => {
  pageRecue = PAGE_FILTREE;
  const formulaireAvant = formulaire();
  formulaire().requestSubmit();
  await attendLesPromesses();

  expect(formulaire()).toBe(formulaireAvant);
});

test("retire un filtre actif sans recharger la page", async () => {
  pageRecue = PAGE_FILTREE;
  formulaire().requestSubmit();
  await attendLesPromesses();
  pageRecue = `
    <div data-filtres-liste-conteneur>
      <form data-filtres-liste action="/admin/beneficiaires">
        <input type="checkbox" name="q[statut_suivi_in][]" value="reporte" />
      </form>
      <div data-filtres-liste-zone="actifs"></div>
    </div>
    <div data-filtres-liste-zone="resultats"><p>Tableau complet</p></div>
  `;

  const clic = new MouseEvent("click", { bubbles: true, cancelable: true });
  document.querySelector("[data-filtres-liste-lien]").dispatchEvent(clic);
  await attendLesPromesses();

  expect(clic.defaultPrevented).toBe(true);
  expect(document.querySelector("input[type=checkbox]").checked).toBe(false);
  expect(document.querySelector("[data-filtres-liste-zone=resultats]").textContent).toContain("Tableau complet");
  expect(window.location.search).toBe("");
});

function typeStructure() { return optionsAutocomplete["filtre-type-recherche"]; }

test("cherche dans les options fournies, sans tenir compte des accents ni de la casse", () => {
  let resultats;
  typeStructure().source("ECOLE", (options) => { resultats = options; });

  expect(global.fetch).not.toHaveBeenCalled();
  expect(resultats.map(typeStructure().templates.suggestion)).toEqual([ "École de la 2e chance" ]);
});

test("affiche toutes les options quand le champ contient le type déjà choisi", () => {
  document.querySelector("[data-filtre-recherche='filtre-type-recherche']").dataset.libelle = "GRETA";
  init();
  let resultats;
  typeStructure().source("GRETA", (options) => { resultats = options; });

  expect(resultats).toHaveLength(3);
});

test("affiche toutes les options quand le champ contient le type qu'on vient de choisir", () => {
  typeStructure().onConfirm({ id: "mission_locale", libelle: "Mission locale" });
  let resultats;
  typeStructure().source("Mission locale", (options) => { resultats = options; });

  expect(resultats).toHaveLength(3);
});

test("coche dans la liste le type choisi", () => {
  typeStructure().onConfirm({ id: "GRETA", libelle: "GRETA" });

  expect(typeStructure().templates.suggestion({ id: "GRETA", libelle: "GRETA" }))
    .toBe("<span class=\"autocomplete__option-choisie\">GRETA</span>");
  expect(typeStructure().templates.suggestion({ id: "mission_locale", libelle: "Mission locale" }))
    .toBe("Mission locale");
});

test("affiche le type choisi tel qu'il est écrit, même avec des caractères spéciaux", () => {
  typeStructure().onConfirm({ id: "x", libelle: "A & <b>" });

  expect(typeStructure().templates.suggestion({ id: "x", libelle: "A & <b>" }))
    .toBe("<span class=\"autocomplete__option-choisie\">A &amp; &lt;b&gt;</span>");
});

test("n'envoie pas le texte saisi dans un filtre, seul l'identifiant choisi compte", () => {
  expect(campagne().name).toBe("");
  expect(typeStructure().name).toBe("");
});

test("affiche toutes les options fournies sans attendre de saisie", () => {
  expect(typeStructure().minLength).toBe(0);
  expect(typeStructure().showAllValues).toBe(true);
  expect(campagne().minLength).toBe(2);
  expect(campagne().showAllValues).toBe(false);
});

test("ouvre la liste des options une fois le menu du filtre affiché, le DSFR prévenant avant", () => {
  jest.useFakeTimers();
  const champ = document.getElementById("filtre-type-recherche");
  const clics = [];
  champ.addEventListener("click", () => clics.push(document.activeElement));

  document.getElementById("filtre-type").dispatchEvent(new Event("dsfr.disclose"));
  expect(clics).toEqual([]);

  jest.runAllTimers();
  expect(clics).toEqual([ champ ]);
  jest.useRealTimers();
});

test("met le focus dans le champ d'une recherche à l'ouverture de son menu, sans ouvrir de liste", () => {
  jest.useFakeTimers();
  const champ = document.getElementById("filtre-structure-recherche");
  const clics = [];
  champ.addEventListener("click", () => clics.push(champ));

  document.getElementById("filtre-structure").dispatchEvent(new Event("dsfr.disclose"));
  jest.runAllTimers();

  expect(document.activeElement).toBe(champ);
  expect(clics).toEqual([]);
  jest.useRealTimers();
});

test("met le focus sur la première date à l'ouverture du menu de période", () => {
  jest.useFakeTimers();

  document.getElementById("filtre-periode").dispatchEvent(new Event("dsfr.disclose"));
  jest.runAllTimers();

  expect(document.activeElement).toBe(document.getElementById("q_debutee_le_gteq"));
  jest.useRealTimers();
});

test("annonce dans chaque filtre une aide propre aux filtres", () => {
  expect(structure().cleAide).toBe("admin.filtres_liste.aide_autocompletion");
  expect(typeStructure().cleAide).toBe("admin.filtres_liste.aide_autocompletion");
});

test("applique l'option choisie", () => {
  typeStructure().onConfirm({ id: "mission_locale", libelle: "Mission locale" });

  expect(parametresDemandes().get("q[type_structure_eq]")).toBe("mission_locale");
});

describe("recherche pendant la saisie", () => {
  function saisit(texte) {
    const champ = document.querySelector("input[type=search]");
    champ.value = texte;
    champ.dispatchEvent(new Event("input", { bubbles: true }));
  }

  function rechargementsDeListe() {
    return global.fetch.mock.calls.filter((appel) => appel[1]?.headers?.Accept === "text/html");
  }

  beforeEach(() => { jest.useFakeTimers(); });
  afterEach(() => { jest.useRealTimers(); });

  test("met à jour la liste après une pause de 300 ms dans la frappe", () => {
    saisit("dup");
    jest.advanceTimersByTime(299);
    expect(rechargementsDeListe()).toHaveLength(0);

    jest.advanceTimersByTime(1);
    expect(rechargementsDeListe()).toHaveLength(1);
    expect(parametresDemandes().get("q[nom_ou_code_contient]")).toBe("dup");
  });

  test("ne recharge la liste qu'une fois pour des frappes rapprochées", () => {
    saisit("d");
    jest.advanceTimersByTime(200);
    saisit("du");
    jest.advanceTimersByTime(200);
    saisit("dup");
    jest.advanceTimersByTime(300);

    expect(rechargementsDeListe()).toHaveLength(1);
    expect(parametresDemandes().get("q[nom_ou_code_contient]")).toBe("dup");
  });

  test("ne crée pas d'entrée d'historique pendant la frappe", async () => {
    const ajouts = jest.spyOn(window.history, "pushState");
    saisit("dup");
    jest.advanceTimersByTime(300);
    jest.useRealTimers();
    await attendLesPromesses();

    expect(ajouts).not.toHaveBeenCalled();
    expect(window.location.search).toContain("dup");
    ajouts.mockRestore();
  });

  test("Entrée lance la recherche tout de suite, sans attendre la pause", () => {
    saisit("dup");
    formulaire().requestSubmit();
    jest.advanceTimersByTime(300);

    expect(rechargementsDeListe()).toHaveLength(1);
  });

  test("le retrait d'un filtre annule la recherche en attente", () => {
    document.querySelector("[data-filtres-liste-zone=actifs]").innerHTML =
      '<a href="/admin/beneficiaires" data-filtres-liste-lien>Reporté</a>';
    saisit("dup");
    document.querySelector("[data-filtres-liste-lien]")
      .dispatchEvent(new MouseEvent("click", { bubbles: true, cancelable: true }));
    jest.advanceTimersByTime(300);

    expect(rechargementsDeListe()).toHaveLength(1);
    expect(rechargementsDeListe()[0][0]).toBe("http://localhost/admin/beneficiaires");
  });
});

describe("annonce du nombre de résultats", () => {
  function zoneAnnonce() {
    return document.querySelector("[data-filtres-liste-annonce]");
  }

  test("prépare une zone lue par les lecteurs d'écran sans être affichée", () => {
    expect(zoneAnnonce().getAttribute("aria-live")).toBe("polite");
    expect(zoneAnnonce().classList.contains("fr-sr-only")).toBe(true);
    expect(zoneAnnonce().textContent).toBe("");
  });

  test("annonce le nombre de résultats après la mise à jour de la liste", async () => {
    pageRecue = `
      <div data-filtres-liste-zone="resultats">
        <p class="fr-table__detail">2 bénéficiaires sélectionnés</p>
        <div class="fr-table__footer"><p class="fr-table__detail">3 bénéficiaires</p></div>
      </div>`;
    formulaire().requestSubmit();
    await attendLesPromesses();

    expect(zoneAnnonce().textContent).toBe("3 bénéficiaires");
  });
});

describe("fermeture du menu", () => {
  let menusFermes;

  beforeEach(() => {
    menusFermes = [];
    window.dsfr = (menu) => ({ collapse: { conceal: () => {
      menusFermes.push(menu.id);
      menu.classList.remove("fr-collapse--expanded");
    } } });
    document.getElementById("filtre-structure").classList.add("fr-collapse--expanded");
  });

  afterEach(() => { delete window.dsfr; });

  function appuieSurEchap(element) {
    element.focus();
    element.dispatchEvent(new KeyboardEvent("keydown", { key: "Escape", bubbles: true }));
  }

  test("ferme le menu et remet le focus sur le bouton du filtre", () => {
    appuieSurEchap(document.getElementById("filtre-structure-recherche"));

    expect(menusFermes).toEqual([ "filtre-structure" ]);
    expect(document.activeElement).toBe(document.getElementById("bouton-structure"));
  });

  test("ferme aussi le menu quand le focus est sur le bouton du filtre", () => {
    appuieSurEchap(document.getElementById("bouton-structure"));

    expect(menusFermes).toEqual([ "filtre-structure" ]);
  });

  test("ne fait rien quand le focus est hors des filtres", () => {
    appuieSurEchap(document.querySelector("input[name=scope]"));

    expect(menusFermes).toEqual([]);
  });

  function quitteLeChampVers(destination) {
    document.getElementById("filtre-structure-recherche")
      .dispatchEvent(new FocusEvent("focusout", { bubbles: true, relatedTarget: destination }));
  }

  test("ferme le menu quand le focus en sort avec Tab", () => {
    quitteLeChampVers(document.getElementById("q_debutee_le_gteq"));

    expect(menusFermes).toEqual([ "filtre-structure" ]);
  });

  test("laisse le menu ouvert quand le focus remonte sur son bouton", () => {
    quitteLeChampVers(document.getElementById("bouton-structure"));

    expect(menusFermes).toEqual([]);
  });

  test("laisse le menu ouvert après un clic dans une zone du menu sans élément cliquable", () => {
    quitteLeChampVers(null);

    expect(menusFermes).toEqual([]);
  });

  test("un clic en dehors ferme le menu sans remettre le focus sur son bouton", () => {
    document.getElementById("filtre-structure-recherche").focus();

    document.querySelector("[data-filtres-liste-zone=resultats]").click();

    expect(menusFermes).toEqual([ "filtre-structure" ]);
    expect(document.activeElement).not.toBe(document.getElementById("bouton-structure"));
  });
});

test("laisse le focus sur le bouton du filtre quand on referme le menu en cliquant dessus", () => {
  document.getElementById("filtre-structure").classList.add("fr-collapse--expanded");
  document.getElementById("filtre-structure-recherche").focus();

  document.getElementById("bouton-structure").click();

  expect(document.activeElement).toBe(document.getElementById("bouton-structure"));
});

describe("ouverture du clavier sur iPhone", () => {
  test("met le focus dans un champ relais pendant le clic qui ouvre un filtre avec recherche", () => {
    document.getElementById("bouton-structure").click();

    expect(document.activeElement.hasAttribute("data-filtres-liste-relais-clavier")).toBe(true);
    expect(document.activeElement.getAttribute("aria-hidden")).toBe("true");
  });

  test("ne passe pas par le champ relais pour un filtre sans recherche", () => {
    document.getElementById("bouton-periode").click();

    expect(document.activeElement).toBe(document.getElementById("bouton-periode"));
  });
});

describe("navigation dans l'historique", () => {
  // jsdom ne sait pas recharger une page : il le signale par une erreur dans la console.
  function nombreRechargements(action) {
    const erreurs = jest.spyOn(console, "error").mockImplementation(() => {});
    action();
    const rechargements = erreurs.mock.calls.filter(([ erreur ]) => String(erreur).includes("navigation"));
    erreurs.mockRestore();
    return rechargements.length;
  }

  function revientSur(url) {
    window.history.replaceState(null, "", url);
    window.dispatchEvent(new PopStateEvent("popstate"));
  }

  it("recharge la page quand les filtres de l'adresse changent", () => {
    expect(nombreRechargements(() => revientSur("/admin/beneficiaires?q=autre"))).toBeGreaterThan(0);
  });

  it("ne recharge pas la page quand seule l'ancre change", () => {
    expect(nombreRechargements(() => revientSur("/admin/beneficiaires#pied-de-page"))).toBe(0);
  });
});

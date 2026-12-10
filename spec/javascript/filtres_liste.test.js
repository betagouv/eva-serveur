/**
 * @jest-environment jsdom
 */

const { init } = require("../../app/assets/javascripts/filtres_liste.js");

let soumissions;
let optionsAutocomplete;

function formulaire() {
  return document.querySelector("[data-filtres-liste]");
}

function change(selecteur) {
  document.querySelector(selecteur).dispatchEvent(new Event("change", { bubbles: true }));
}

beforeEach(() => {
  soumissions = [];
  optionsAutocomplete = {};
  global.I18n = { t: (cle) => cle };
  global.initialiseAutocomplete = (options) => { optionsAutocomplete[options.id] = options; };
  global.fetch = jest.fn(() => Promise.resolve({
    json: () => Promise.resolve([ { id: 7, libelle: "Parcours complet", code: "PC" } ])
  }));
  document.body.innerHTML = `
    <form data-filtres-liste>
      <input type="search" name="q[nom_ou_code_contient]" value="" />
      <div data-filtre-recherche="filtre-campagne-recherche" data-url="/admin/campagnes.json"
           data-champs="libelle_or_code" data-ordre="libelle_asc" data-affichage="libelle"
           data-libelle="Ancienne">
        <div data-autocomplete></div>
        <input type="hidden" name="q[evaluations_campagne_id_eq]" value="" />
      </div>
      <div data-filtre-recherche="filtre-structure-recherche" data-url="/admin/structures.json"
           data-champs="nom_or_code_postal" data-ordre="lower_nom_asc" data-affichage="display_name"
           data-libelle="">
        <div data-autocomplete></div>
        <input type="hidden" name="q[evaluations_campagne_compte_structure_id_eq]" value="" />
      </div>
      <div data-filtre-recherche="filtre-type-recherche" data-affichage="libelle" data-libelle=""
           data-options='[{"id":"GRETA","libelle":"GRETA"},{"id":"ecole","libelle":"École de la 2e chance"},{"id":"mission_locale","libelle":"Mission locale"}]'>
        <div data-autocomplete></div>
        <input type="hidden" name="q[type_structure_eq]" value="" />
      </div>
      <input type="checkbox" name="q[statut_suivi_in][]" value="reporte" />
      <input type="date" name="q[created_at_gteq]" value="" />
    </form>
    <input type="checkbox" name="scope" value="illettrisme_potentiel" form="formulaire-filtres" />
  `;
  formulaire().id = "formulaire-filtres";
  formulaire().requestSubmit = () => {
    formulaire().dispatchEvent(new Event("submit", { cancelable: true }));
    soumissions.push(new FormData(formulaire()));
  };
  init();
});

test("applique le filtre dès qu'un statut de suivi est coché", () => {
  document.querySelector("input[type=checkbox]").checked = true;
  change("input[type=checkbox]");

  expect(soumissions).toHaveLength(1);
  expect(soumissions[0].getAll("q[statut_suivi_in][]")).toEqual([ "reporte" ]);
});

test("applique le filtre dès qu'une case rattachée au formulaire hors de celui-ci est cochée", () => {
  document.querySelector("input[name=scope]").checked = true;
  change("input[name=scope]");

  expect(soumissions).toHaveLength(1);
  expect(soumissions[0].get("scope")).toEqual("illettrisme_potentiel");
});

test("applique le filtre dès qu'une date est choisie", () => {
  document.querySelector("input[type=date]").value = "2025-01-01";
  change("input[type=date]");

  expect(soumissions[0].get("q[created_at_gteq]")).toBe("2025-01-01");
});

test("n'envoie pas les champs vides", () => {
  document.querySelector("input[type=date]").value = "2025-01-01";
  change("input[type=date]");

  expect(soumissions[0].has("q[nom_ou_code_contient]")).toBe(false);
  expect(soumissions[0].has("q[evaluations_campagne_id_eq]")).toBe(false);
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

  expect(soumissions[0].get("q[evaluations_campagne_id_eq]")).toBe("7");
});

test("applique la structure choisie, sans envoyer la campagne vide", () => {
  structure().onConfirm({ id: 3, display_name: "Mission locale" });

  expect(soumissions[0].get("q[evaluations_campagne_compte_structure_id_eq]")).toBe("3");
  expect(soumissions[0].has("q[evaluations_campagne_id_eq]")).toBe(false);
});

function typeStructure() { return optionsAutocomplete["filtre-type-recherche"]; }

test("cherche dans les options fournies, sans tenir compte des accents ni de la casse", () => {
  let resultats;
  typeStructure().source("ECOLE", (options) => { resultats = options; });

  expect(global.fetch).not.toHaveBeenCalled();
  expect(resultats.map(typeStructure().templates.suggestion)).toEqual([ "École de la 2e chance" ]);
});

test("applique l'option choisie", () => {
  typeStructure().onConfirm({ id: "mission_locale", libelle: "Mission locale" });

  expect(soumissions[0].get("q[type_structure_eq]")).toBe("mission_locale");
});

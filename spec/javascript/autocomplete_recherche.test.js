/**
 * @jest-environment jsdom
 */

const { initialiseAutocomplete } = require("../../app/assets/javascripts/autocomplete_recherche.js");

let optionsAutocomplete;

beforeEach(() => {
  global.I18n = { t: (cle) => cle };
  global.accessibleAutocomplete = (options) => {
    optionsAutocomplete = options;
    options.element.innerHTML = "<input type=\"text\" /><ul role=\"listbox\"></ul>";
  };
  document.body.innerHTML = "<div id=\"conteneur\"></div>";
});

function initialise(options = {}) {
  initialiseAutocomplete({
    ...options,
    element: document.querySelector("#conteneur"),
    id: "recherche",
    name: "recherche",
    source: () => {},
    templates: { inputValue: (r) => r, suggestion: (r) => r }
  });
}

test("donne au champ le style de saisie du DSFR", () => {
  initialise();

  expect(optionsAutocomplete.inputClasses).toBe("fr-input");
});

test("n'affiche toutes les valeurs que si on le demande", () => {
  initialise();
  expect(optionsAutocomplete.showAllValues).toBe(false);

  initialise({ showAllValues: true });
  expect(optionsAutocomplete.showAllValues).toBe(true);
});

test("annonce le nombre de caractères à saisir avec un texte traduit", () => {
  global.I18n = { t: (cle, options) => `${cle} ${options.count}` };
  initialise();

  expect(optionsAutocomplete.tStatusQueryTooShort(2)).toBe("recherche_compte.saisie_trop_courte 2");
});

test("annonce l'aide de la recherche de comptes par défaut", () => {
  initialise();

  expect(optionsAutocomplete.tAssistiveHint()).toBe("recherche_compte.assistive_hint");
});

test("annonce l'aide fournie à la place de celle de la recherche de comptes", () => {
  initialise({ cleAide: "admin.filtres_liste.aide_autocompletion" });

  expect(optionsAutocomplete.tAssistiveHint()).toBe("admin.filtres_liste.aide_autocompletion");
});

test("retire la liste des suggestions de la tabulation, pour que Tab passe au champ suivant", () => {
  initialise();

  expect(document.querySelector("#conteneur [role=listbox]").getAttribute("tabindex")).toBe("-1");
});

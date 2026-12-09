/**
 * @jest-environment jsdom
 */

const { initialiseAutocomplete } = require("../../app/assets/javascripts/autocomplete_recherche.js");

let optionsAutocomplete;

beforeEach(() => {
  global.I18n = { t: (cle) => cle };
  global.accessibleAutocomplete = (options) => {
    optionsAutocomplete = options;
    options.element.innerHTML = "<input type=\"text\" />";
  };
  document.body.innerHTML = "<div id=\"conteneur\"></div>";
});

function initialise() {
  initialiseAutocomplete({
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

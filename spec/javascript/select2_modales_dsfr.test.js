/**
 * @jest-environment jsdom
 */

const { rattacheSelect2AuxModales } = require("../../app/assets/javascripts/select2_modales_dsfr.js");

let appels;

beforeEach(() => {
  appels = [];
  global.$ = (cible) => {
    if (typeof cible === "string") {
      return { each: (rappel) => document.querySelectorAll(cible).forEach((element, index) => rappel(index, element)) };
    }
    return {
      select2: (options) => appels.push({ select: cible, options }),
      closest: (selecteur) => cible.closest(selecteur)
    };
  };
});

afterEach(() => {
  delete global.$;
});

test("recrée le select2 d'une modale avec la modale comme conteneur de sa liste", () => {
  document.body.innerHTML = `
    <div class="fr-modal" id="modale">
      <select id="role" class="select2-hidden-accessible"></select>
    </div>`;

  rattacheSelect2AuxModales();

  const select = document.getElementById("role");
  expect(appels).toEqual([
    { select, options: "destroy" },
    { select, options: { allowClear: true, dropdownParent: document.getElementById("modale") } }
  ]);
});

test("ne touche pas un select2 hors d'une modale", () => {
  document.body.innerHTML = `<select class="select2-hidden-accessible"></select>`;

  rattacheSelect2AuxModales();

  expect(appels).toEqual([]);
});

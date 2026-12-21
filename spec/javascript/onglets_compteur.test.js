/**
 * @jest-environment jsdom
 */

require("../../app/assets/javascripts/onglets_compteur.js");

function afficheOnglets(courant) {
  const onglet = (numero) => `
    <li role="presentation">
      <a href="/liste?onglet=${numero}" id="onglet-${numero}" role="tab"
         aria-selected="${numero === courant}" tabindex="${numero === courant ? 0 : -1}">
        Onglet ${numero}
      </a>
    </li>`;
  document.body.innerHTML = `
    <div data-onglets-compteur>
      <ul role="tablist">${[ 1, 2, 3 ].map(onglet).join("")}</ul>
    </div>`;
}

function onglet(numero) {
  return document.getElementById(`onglet-${numero}`);
}

function appuie(touche, numero) {
  onglet(numero).dispatchEvent(new KeyboardEvent("keydown", { key: touche, bubbles: true }));
}

beforeEach(() => afficheOnglets(1));

test.each([
  [ "ArrowRight", 1, 2 ],
  [ "ArrowRight", 3, 1 ],
  [ "ArrowLeft", 1, 3 ],
  [ "ArrowLeft", 2, 1 ],
  [ "Home", 3, 1 ],
  [ "End", 1, 3 ]
])("%s depuis l'onglet %i place le focus sur l'onglet %i", (touche, depart, arrivee) => {
  onglet(depart).focus();

  appuie(touche, depart);

  expect(document.activeElement).toBe(onglet(arrivee));
  expect(onglet(arrivee).getAttribute("tabindex")).toBe("0");
  expect(onglet(depart).getAttribute("tabindex")).toBe("-1");
});

test("ignore les autres touches", () => {
  onglet(1).focus();

  appuie("ArrowDown", 1);

  expect(document.activeElement).toBe(onglet(1));
});

test("rend le focus à l'onglet choisi une fois la liste actualisée", () => {
  onglet(2).dispatchEvent(new MouseEvent("click", { bubbles: true }));
  afficheOnglets(2);

  document.dispatchEvent(new CustomEvent("resultats-actualises"));

  expect(document.activeElement).toBe(onglet(2));
});

test("ne prend pas le focus quand la liste est actualisée par les filtres", () => {
  document.dispatchEvent(new CustomEvent("resultats-actualises"));

  expect(document.activeElement).toBe(document.body);
});

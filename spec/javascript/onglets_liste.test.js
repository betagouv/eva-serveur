/**
 * @jest-environment jsdom
 */

const { init } = require("../../app/assets/javascripts/onglets_liste.js");

const ONGLETS = (courant) => `
  <nav class="onglets-liste">
    <a href="/liste" ${courant === "tous" ? 'aria-current="page"' : ""}>Tous</a>
    <a href="/liste?scope=difficulte" ${courant === "difficulte" ? 'aria-current="page"' : ""}>En difficulté</a>
  </nav>
`;

function remplaceLesOnglets(courant) {
  document.querySelector(".onglets-liste").outerHTML = ONGLETS(courant);
  document.dispatchEvent(new CustomEvent("resultats-actualises"));
}

beforeAll(() => init());

beforeEach(() => {
  document.body.innerHTML = `${ONGLETS("tous")}<input id="recherche" />`;
});

test("rend le focus à l'onglet courant quand la liste a été rechargée après un clic sur un onglet", () => {
  document.querySelector("a[href='/liste?scope=difficulte']").click();
  window.history.pushState({}, "", "/liste?scope=difficulte");
  remplaceLesOnglets("difficulte");

  expect(document.activeElement.textContent).toBe("En difficulté");
});

test("laisse le focus dans la recherche quand le chargement de l'onglet a été remplacé par celui de la recherche", () => {
  document.querySelector("a[href='/liste?scope=difficulte']").click();
  window.history.pushState({}, "", "/liste?q=dupont");
  document.getElementById("recherche").focus();
  remplaceLesOnglets("tous");

  expect(document.activeElement.id).toBe("recherche");
});

test("laisse le focus en place quand la liste a été rechargée par un filtre", () => {
  document.getElementById("recherche").focus();
  remplaceLesOnglets("tous");

  expect(document.activeElement.id).toBe("recherche");
});

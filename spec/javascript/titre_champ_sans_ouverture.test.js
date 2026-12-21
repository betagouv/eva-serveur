/**
 * @jest-environment jsdom
 */

const { empecheOuvertureParTitre } = require("../../app/assets/javascripts/titre_champ_sans_ouverture.js");

beforeAll(() => {
  empecheOuvertureParTitre(document);
});

function cliqueSur(element) {
  const evenement = new MouseEvent("click", { bubbles: true, cancelable: true });
  element.dispatchEvent(evenement);
  return evenement;
}

afterEach(() => {
  delete global.$;
});

test("le titre d'un select2 n'ouvre pas le select natif et donne le focus au select2", () => {
  document.body.innerHTML = `
    <label for="categorie">Catégorie</label>
    <select id="categorie" class="select2-hidden-accessible"></select>
    <p>autre élément</p>
    <span class="select2"><span class="select2-selection" tabindex="0"></span></span>`;
  const conteneur = document.querySelector(".select2");
  global.$ = (element) => ({
    data: (cle) => (cle === "select2" && element.id === "categorie" ? { $container: [conteneur] } : undefined)
  });

  const evenement = cliqueSur(document.querySelector("label"));

  expect(evenement.defaultPrevented).toBe(true);
  expect(document.activeElement).toBe(document.querySelector(".select2-selection"));
});

test("le titre d'un champ fichier n'ouvre pas les fichiers et donne le focus au champ", () => {
  document.body.innerHTML = `
    <label for="illustration">Illustration</label>
    <input id="illustration" type="file">`;

  const evenement = cliqueSur(document.querySelector("label"));

  expect(evenement.defaultPrevented).toBe(true);
  expect(document.activeElement).toBe(document.getElementById("illustration"));
});

test("le titre englobant un champ fichier n'ouvre pas les fichiers", () => {
  document.body.innerHTML = `<label>Audio <input type="file"></label>`;

  expect(cliqueSur(document.querySelector("label")).defaultPrevented).toBe(true);
});

test("un clic sur le champ fichier lui-même garde son comportement", () => {
  document.body.innerHTML = `<label>Audio <input type="file"></label>`;

  expect(cliqueSur(document.querySelector("input")).defaultPrevented).toBe(false);
});

test("le titre d'un champ texte garde son comportement", () => {
  document.body.innerHTML = `
    <label for="titre">Titre</label>
    <input id="titre" type="text">`;

  expect(cliqueSur(document.querySelector("label")).defaultPrevented).toBe(false);
});

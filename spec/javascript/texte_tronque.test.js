/**
 * @jest-environment jsdom
 */

const { marqueTextesTronques } = require("../../app/assets/javascripts/texte_tronque.js");

function texte(largeurContenu, largeurVisible, html = "<span class=\"texte-tronque\" data-info-bulle=\"bulle\">Texte</span>") {
  document.body.innerHTML = html;
  const element = document.querySelector(".texte-tronque");
  Object.defineProperty(element, "scrollWidth", { value: largeurContenu });
  Object.defineProperty(element, "clientWidth", { value: largeurVisible });
  Object.defineProperty(element, "scrollHeight", { value: 24 });
  Object.defineProperty(element, "clientHeight", { value: 24 });
  return element;
}

test("marque le texte tronqué et le rend focusable au clavier", () => {
  const element = texte(200, 100);

  marqueTextesTronques(document);

  expect(element.hasAttribute("data-tronque")).toBe(true);
  expect(element.getAttribute("tabindex")).toBe("0");
  expect(element.getAttribute("aria-describedby")).toBe("bulle");
});

test("ne marque pas un texte qui tient en entier", () => {
  const element = texte(100, 100);

  marqueTextesTronques(document);

  expect(element.hasAttribute("data-tronque")).toBe(false);
  expect(element.hasAttribute("tabindex")).toBe(false);
  expect(element.hasAttribute("aria-describedby")).toBe(false);
});

test("retire la marque quand le texte tient de nouveau", () => {
  const element = texte(100, 100, "<span class=\"texte-tronque\" data-info-bulle=\"bulle\" aria-describedby=\"bulle\" data-tronque tabindex=\"0\">Texte</span>");

  marqueTextesTronques(document);

  expect(element.hasAttribute("data-tronque")).toBe(false);
  expect(element.hasAttribute("tabindex")).toBe(false);
  expect(element.hasAttribute("aria-describedby")).toBe(false);
});

test("ne touche pas à la tabulation d'un lien", () => {
  const element = texte(200, 100, "<a class=\"texte-tronque\" data-info-bulle=\"bulle\" href=\"#\">Texte</a>");

  marqueTextesTronques(document);

  expect(element.hasAttribute("data-tronque")).toBe(true);
  expect(element.hasAttribute("tabindex")).toBe(false);
  expect(element.getAttribute("aria-describedby")).toBe("bulle");
});

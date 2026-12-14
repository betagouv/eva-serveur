/**
 * @jest-environment jsdom
 */

global.I18n = { t: (cle) => cle };

require("../../app/assets/javascripts/bouton_menu_actions.js");

const LIGNE = `
  <tr>
    <td class="col-actions">
      <div class="menu-actions">
        <div class="table_actions"><a href="/voir">Voir</a></div>
      </div>
    </td>
  </tr>`;

function afficheTableau(nombreLignes) {
  document.body.innerHTML = `<div data-filtres-liste-zone="resultats"><table><tbody>${LIGNE.repeat(nombreLignes)}</tbody></table></div>`;
}

function remplaceTableau(nombreLignes) {
  afficheTableau(nombreLignes);
  document.dispatchEvent(new CustomEvent("resultats-actualises"));
}

test("ajoute un bouton de menu à chaque ligne au chargement de la page", () => {
  afficheTableau(2);

  document.dispatchEvent(new Event("DOMContentLoaded"));

  const boutons = document.querySelectorAll("td.col-actions .bouton-menu");
  expect(boutons).toHaveLength(2);
  expect(boutons[0].getAttribute("aria-label")).toBe("components.bouton_menu_actions.label");
});

test("ajoute un bouton de menu aux lignes affichées après un filtrage", () => {
  afficheTableau(1);
  document.dispatchEvent(new Event("DOMContentLoaded"));

  remplaceTableau(3);

  expect(document.querySelectorAll("td.col-actions .bouton-menu")).toHaveLength(3);
});

test("n'ajoute pas de second bouton quand les résultats sont actualisés de nouveau", () => {
  remplaceTableau(1);

  document.dispatchEvent(new CustomEvent("resultats-actualises"));

  expect(document.querySelectorAll("td.col-actions .bouton-menu")).toHaveLength(1);
});

test("ouvre le menu d'une ligne affichée après un filtrage", () => {
  remplaceTableau(1);

  document.querySelector(".bouton-menu").click();

  expect(document.querySelector(".table_actions").classList.contains("montrer")).toBe(true);
});

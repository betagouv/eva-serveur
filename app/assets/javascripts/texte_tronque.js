function estTronque(element) {
  return element.scrollWidth > element.clientWidth || element.scrollHeight > element.clientHeight;
}

function marqueTextesTronques(racine) {
  racine.querySelectorAll(".texte-tronque").forEach((element) => {
    const tronque = estTronque(element);
    element.toggleAttribute("data-tronque", tronque);
    // Relier l'info-bulle à un texte entier ferait lire ce texte deux fois aux lecteurs d'écran.
    if (tronque) {
      element.setAttribute("aria-describedby", element.dataset.infoBulle);
    } else {
      element.removeAttribute("aria-describedby");
    }
    if (element.tagName === "A") return;

    if (tronque) {
      element.setAttribute("tabindex", "0");
    } else {
      element.removeAttribute("tabindex");
    }
  });
}

if (typeof document !== "undefined") {
  document.addEventListener("DOMContentLoaded", () => {
    marqueTextesTronques(document);
    window.addEventListener("resize", () => marqueTextesTronques(document));
    document.addEventListener("resultats-actualises", () => marqueTextesTronques(document));
  });
}

// Pour les tests
if (typeof module !== "undefined") module.exports = { marqueTextesTronques };

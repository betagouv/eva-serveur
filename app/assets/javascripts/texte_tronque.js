function estTronque(element) {
  return element.scrollWidth > element.clientWidth || element.scrollHeight > element.clientHeight;
}

function marqueTextesTronques(racine) {
  racine.querySelectorAll(".texte-tronque").forEach((element) => {
    const tronque = estTronque(element);
    element.toggleAttribute("data-tronque", tronque);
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
  });
}

// Pour les tests
if (typeof module !== "undefined") module.exports = { marqueTextesTronques };

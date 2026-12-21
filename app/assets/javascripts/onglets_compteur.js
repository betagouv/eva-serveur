(function() {
  var ONGLET = "[data-onglets-compteur] [role=tab]";
  var ongletChoisi = false;

  function cible(onglets, index, touche) {
    switch (touche) {
      case "ArrowRight": return onglets[(index + 1) % onglets.length];
      case "ArrowLeft": return onglets[(index - 1 + onglets.length) % onglets.length];
      case "Home": return onglets[0];
      case "End": return onglets[onglets.length - 1];
    }
  }

  function deplaceFocus(depart, arrivee) {
    depart.setAttribute("tabindex", "-1");
    arrivee.setAttribute("tabindex", "0");
    arrivee.focus();
  }

  document.addEventListener("keydown", function(evenement) {
    var onglet = evenement.target.closest(ONGLET);
    if (!onglet) return;
    var onglets = Array.from(onglet.closest("[role=tablist]").querySelectorAll("[role=tab]"));
    var arrivee = cible(onglets, onglets.indexOf(onglet), evenement.key);
    if (!arrivee) return;
    evenement.preventDefault();
    deplaceFocus(onglet, arrivee);
  });

  document.addEventListener("click", function(evenement) {
    if (evenement.target.closest(ONGLET)) ongletChoisi = true;
  });

  // La liste remplace les onglets : sans cela, le focus serait perdu après le choix d'un onglet.
  document.addEventListener("resultats-actualises", function() {
    if (!ongletChoisi) return;
    ongletChoisi = false;
    var courant = document.querySelector(ONGLET + "[aria-selected=true]");
    if (courant) courant.focus();
  });
})();

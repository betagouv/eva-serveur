(function() {
  var urlOngletChoisi = null;

  // Les onglets sont rechargés avec la liste : sans cela, le focus serait perdu après le choix d'un onglet.
  // L'URL évite de voler le focus si le chargement de l'onglet a été remplacé par un autre (recherche, filtre).
  function init() {
    document.addEventListener("click", function(evenement) {
      var onglet = evenement.target.closest(".onglets-liste a");
      if (onglet) urlOngletChoisi = onglet.href;
    });
    document.addEventListener("resultats-actualises", function() {
      var ongletRecharge = urlOngletChoisi === window.location.href;
      urlOngletChoisi = null;
      if (!ongletRecharge) return;
      var courant = document.querySelector(".onglets-liste a[aria-current=page]");
      if (courant) courant.focus();
    });
  }

  if (typeof module !== "undefined") { module.exports = { init }; }
  else { document.addEventListener("DOMContentLoaded", init); }
})();

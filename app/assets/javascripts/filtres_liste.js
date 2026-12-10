(function() {
  function retireChampsVides(formulaire) {
    formulaire.querySelectorAll("input:not([type=checkbox]):not([type=submit])").forEach(function(champ) {
      if (champ.value === "") champ.disabled = true;
    });
  }

  function cherche(filtre, recherche, afficheResultats) {
    var parametres = new URLSearchParams({ order: filtre.dataset.ordre });
    parametres.set("q[" + filtre.dataset.champs + "_i_cont]", recherche);
    fetch(filtre.dataset.url + "?" + parametres.toString(), { headers: { Accept: "application/json" } })
      .then(function(reponse) { return reponse.json(); })
      .then(afficheResultats);
  }

  function normalise(texte) {
    return texte.normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase();
  }

  function chercheDansOptions(filtre, recherche, afficheResultats) {
    var options = JSON.parse(filtre.dataset.options);
    afficheResultats(options.filter(function(option) {
      return normalise(option[filtre.dataset.affichage]).includes(normalise(recherche));
    }));
  }

  function initialiseFiltreRecherche(formulaire, filtre) {
    var champId = filtre.querySelector("input[type=hidden]");
    var affiche = function(resultat) { return resultat ? resultat[filtre.dataset.affichage] : ""; };
    initialiseAutocomplete({
      element: filtre.querySelector("[data-autocomplete]"),
      id: filtre.dataset.filtreRecherche,
      defaultValue: filtre.dataset.libelle,
      minLength: 2,
      source: function(recherche, afficheResultats) {
        if (filtre.dataset.options) chercheDansOptions(filtre, recherche, afficheResultats);
        else cherche(filtre, recherche, afficheResultats);
      },
      templates: { inputValue: affiche, suggestion: affiche },
      onConfirm: function(resultat) {
        if (!resultat) return;
        champId.value = resultat.id;
        formulaire.requestSubmit();
      }
    });
  }

  function fermeMenusAuClicExterieur() {
    document.addEventListener("click", function(evenement) {
      document.querySelectorAll("[data-filtres-liste] .fr-collapse--expanded").forEach(function(menu) {
        var bouton = document.querySelector("[aria-controls='" + menu.id + "']");
        if (menu.contains(evenement.target) || (bouton && bouton.contains(evenement.target))) return;
        if (window.dsfr) window.dsfr(menu).collapse.conceal();
      });
    });
  }

  function init() {
    document.querySelectorAll("[data-filtres-liste]").forEach(function(formulaire) {
      formulaire.addEventListener("submit", function() { retireChampsVides(formulaire); });
      document.addEventListener("change", function(evenement) {
        if (evenement.target.form === formulaire &&
            evenement.target.matches("input[type=checkbox], input[type=date]")) {
          formulaire.requestSubmit();
        }
      });
      formulaire.querySelectorAll("[data-filtre-recherche]").forEach(function(filtre) {
        initialiseFiltreRecherche(formulaire, filtre);
      });
    });
    fermeMenusAuClicExterieur();
  }

  if (typeof module !== "undefined") { module.exports = { init }; }
  else { document.addEventListener("DOMContentLoaded", init); }
})();

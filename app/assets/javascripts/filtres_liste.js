(function() {
  function urlFiltree(formulaire) {
    var parametres = new URLSearchParams();
    new FormData(formulaire).forEach(function(valeur, nom) {
      if (valeur !== "") parametres.append(nom, valeur);
    });
    var requete = parametres.toString();
    return formulaire.action.split("?")[0] + (requete ? "?" + requete : "");
  }

  function remplace(page, selecteur) {
    var actuel = document.querySelector(selecteur);
    var nouveau = page.querySelector(selecteur);
    if (actuel && nouveau) actuel.replaceWith(document.importNode(nouveau, true));
  }

  function actualise(url, avecFormulaire) {
    return fetch(url, { headers: { Accept: "text/html" } })
      .then(function(reponse) { return reponse.text(); })
      .then(function(html) {
        var page = new DOMParser().parseFromString(html, "text/html");
        if (avecFormulaire) {
          remplace(page, "[data-filtres-liste-conteneur]");
          initialiseFormulaires();
        } else {
          remplace(page, "[data-filtres-liste-zone=actifs]");
        }
        remplace(page, "[data-filtres-liste-zone=resultats]");
        window.history.pushState({ filtresListe: true }, "", url);
        document.dispatchEvent(new CustomEvent("resultats-actualises"));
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

  function initialiseFormulaires() {
    document.querySelectorAll("[data-filtres-liste]").forEach(function(formulaire) {
      formulaire.querySelectorAll("[data-filtre-recherche]").forEach(function(filtre) {
        initialiseFiltreRecherche(formulaire, filtre);
      });
    });
  }

  function estFiltre(formulaire) {
    return formulaire && formulaire.matches("[data-filtres-liste]");
  }

  var ecouteursInstalles = false;

  function init() {
    initialiseFormulaires();
    if (ecouteursInstalles) return;
    ecouteursInstalles = true;
    document.addEventListener("submit", function(evenement) {
      if (!estFiltre(evenement.target)) return;
      evenement.preventDefault();
      actualise(urlFiltree(evenement.target), false);
    });
    document.addEventListener("change", function(evenement) {
      if (estFiltre(evenement.target.form) &&
          evenement.target.matches("input[type=checkbox], input[type=radio], input[type=date]")) {
        evenement.target.form.requestSubmit();
      }
    });
    document.addEventListener("click", function(evenement) {
      var lien = evenement.target.closest("[data-filtres-liste-lien]");
      if (!lien) return;
      evenement.preventDefault();
      actualise(lien.href, true);
    });
    window.addEventListener("popstate", function() { window.location.reload(); });
    fermeMenusAuClicExterieur();
  }

  if (typeof module !== "undefined") { module.exports = { init }; }
  else { document.addEventListener("DOMContentLoaded", init); }
})();

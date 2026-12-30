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

  function zoneAnnonce() {
    var zone = document.querySelector("[data-filtres-liste-annonce]");
    if (zone) return zone;
    zone = document.createElement("p");
    zone.className = "fr-sr-only";
    zone.setAttribute("aria-live", "polite");
    zone.setAttribute("data-filtres-liste-annonce", "");
    document.body.appendChild(zone);
    return zone;
  }

  function annonceNombreResultats() {
    var nombre = document.querySelector("[data-filtres-liste-zone=resultats] .fr-table__footer .fr-table__detail");
    if (nombre) zoneAnnonce().textContent = nombre.textContent.trim();
  }

  var DELAI_SAISIE = 300;
  var saisieEnAttente = null;
  var requeteEnCours = null;
  var adresseAffichee = null;

  function adresseSansAncre() {
    return window.location.pathname + window.location.search;
  }

  function rechargeSiAdresseChangee() {
    if (adresseSansAncre() !== adresseAffichee) window.location.reload();
  }

  function annuleSaisieEnAttente() {
    clearTimeout(saisieEnAttente);
    saisieEnAttente = null;
  }

  function actualise(url, avecFormulaire, pendantLaSaisie) {
    if (requeteEnCours) requeteEnCours.abort();
    requeteEnCours = new AbortController();
    return fetch(url, { headers: { Accept: "text/html" }, signal: requeteEnCours.signal })
      .then(function(reponse) { return reponse.text(); })
      .then(function(html) {
        var page = new DOMParser().parseFromString(html, "text/html");
        if (avecFormulaire) {
          remplace(page, "[data-filtres-liste-conteneur]");
          initialiseFormulaires();
        } else {
          remplace(page, "[data-filtres-liste-zone=actifs]");
        }
        remplace(page, "[data-filtres-liste-zone=onglets]");
        remplace(page, "[data-filtres-liste-zone=resultats]");
        annonceNombreResultats();
        if (pendantLaSaisie) window.history.replaceState({ filtresListe: true }, "", url);
        else window.history.pushState({ filtresListe: true }, "", url);
        adresseAffichee = adresseSansAncre();
        document.dispatchEvent(new CustomEvent("resultats-actualises"));
      })
      .catch(function(erreur) { if (erreur.name !== "AbortError") throw erreur; });
  }

  function cherche(filtre, recherche, afficheResultats) {
    var parametres = new URLSearchParams({ order: filtre.dataset.ordre });
    parametres.set("q[" + filtre.dataset.champs + "_i_cont]", recherche);
    fetch(filtre.dataset.url + "?" + parametres.toString(), { headers: { Accept: "application/json" } })
      .then(function(reponse) { return reponse.json(); })
      .then(afficheResultats);
  }

  function echappe(texte) {
    var element = document.createElement("span");
    element.textContent = texte;
    return element.innerHTML;
  }

  function normalise(texte) {
    return texte.normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase();
  }

  function chercheDansOptions(filtre, recherche, libelleChoisi, afficheResultats) {
    var options = JSON.parse(filtre.dataset.options);
    // Revenir dans le champ qui affiche le type choisi montre de nouveau toute la liste.
    if (recherche === libelleChoisi) return afficheResultats(options);
    afficheResultats(options.filter(function(option) {
      return normalise(option[filtre.dataset.affichage]).includes(normalise(recherche));
    }));
  }

  function initialiseFiltreRecherche(formulaire, filtre) {
    var champId = filtre.querySelector("input[type=hidden]");
    var affiche = function(resultat) { return resultat ? resultat[filtre.dataset.affichage] : ""; };
    var listeFixe = Boolean(filtre.dataset.options);
    var libelleChoisi = filtre.dataset.libelle;
    initialiseAutocomplete({
      element: filtre.querySelector("[data-autocomplete]"),
      id: filtre.dataset.filtreRecherche,
      // Sans nom, le texte saisi n'est pas envoyé : l'identifiant choisi est dans le champ caché.
      name: "",
      cleAide: "admin.filtres_liste.aide_autocompletion",
      defaultValue: libelleChoisi,
      minLength: listeFixe ? 0 : 2,
      showAllValues: listeFixe,
      source: function(recherche, afficheResultats) {
        if (listeFixe) chercheDansOptions(filtre, recherche, libelleChoisi, afficheResultats);
        else cherche(filtre, recherche, afficheResultats);
      },
      templates: { inputValue: affiche, suggestion: function(resultat) {
        var libelle = affiche(resultat);
        var choisi = listeFixe && String(resultat.id) === champId.value;
        return choisi ? "<span class=\"autocomplete__option-choisie\">" + echappe(libelle) + "</span>" : libelle;
      } },
      onConfirm: function(resultat) {
        if (!resultat) return;
        champId.value = resultat.id;
        libelleChoisi = affiche(resultat);
        formulaire.requestSubmit();
      }
    });
    focaliseALOuvertureDuMenu(filtre.closest(".fr-collapse"), "[data-autocomplete] input", listeFixe);
  }

  // Le DSFR émet dsfr.disclose avant d'afficher le menu : un focus immédiat sur un champ caché
  // serait ignoré. L'autocomplétion n'affiche toutes les valeurs d'une liste fixe qu'au clic.
  function focaliseALOuvertureDuMenu(menu, selecteurChamp, ouvreLaListe) {
    if (!menu) return;
    menu.addEventListener("dsfr.disclose", function() {
      setTimeout(function() {
        var champ = menu.querySelector(selecteurChamp);
        champ.focus();
        if (ouvreLaListe) champ.click();
      }, 0);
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

  function fermeMenuAvecEchap() {
    document.addEventListener("keydown", function(evenement) {
      if (evenement.key !== "Escape" || !window.dsfr) return;
      document.querySelectorAll("[data-filtres-liste] .fr-collapse--expanded").forEach(function(menu) {
        var bouton = document.querySelector("[aria-controls='" + menu.id + "']");
        if (!menu.contains(evenement.target) && evenement.target !== bouton) return;
        window.dsfr(menu).collapse.conceal();
        if (bouton) bouton.focus();
      });
    });
  }

  // Sans destination (clic dans une zone du menu sans élément cliquable), le menu reste ouvert.
  function fermeMenuQuandLeFocusEnSort() {
    document.addEventListener("focusout", function(evenement) {
      var destination = evenement.relatedTarget;
      if (!destination || !window.dsfr) return;
      document.querySelectorAll("[data-filtres-liste] .fr-collapse--expanded").forEach(function(menu) {
        var bouton = document.querySelector("[aria-controls='" + menu.id + "']");
        var dansLeFiltre = function(element) { return menu.contains(element) || element === bouton; };
        if (dansLeFiltre(evenement.target) && !dansLeFiltre(destination)) window.dsfr(menu).collapse.conceal();
      });
    });
  }

  // Safari et Firefox ne donnent pas le focus à un bouton cliqué : à la fermeture du menu,
  // le focus resté dans le champ masqué partirait en haut de la page.
  function focaliseLeBoutonCliqueDuFiltre() {
    document.addEventListener("click", function(evenement) {
      var bouton = evenement.target.closest("[data-filtres-liste] button[aria-controls]");
      if (!bouton) return;
      var menu = document.getElementById(bouton.getAttribute("aria-controls"));
      var sOuvre = menu && !menu.classList.contains("fr-collapse--expanded");
      if (sOuvre && menu.querySelector("[data-autocomplete]")) champRelaisClavier().focus();
      else bouton.focus();
    });
  }

  // iOS n'ouvre le clavier que pour un focus donné pendant le clic, avant que le DSFR affiche le menu.
  function champRelaisClavier() {
    var champ = document.querySelector("[data-filtres-liste-relais-clavier]");
    if (champ) return champ;
    champ = document.createElement("input");
    champ.type = "text";
    champ.tabIndex = -1;
    champ.setAttribute("aria-hidden", "true");
    champ.setAttribute("data-filtres-liste-relais-clavier", "");
    champ.className = "filtres-liste__relais-clavier";
    document.body.appendChild(champ);
    return champ;
  }

  function initialiseFormulaires() {
    document.querySelectorAll("[data-filtres-liste]").forEach(function(formulaire) {
      formulaire.querySelectorAll("[data-filtre-recherche]").forEach(function(filtre) {
        initialiseFiltreRecherche(formulaire, filtre);
      });
      formulaire.querySelectorAll(".fr-collapse").forEach(function(menu) {
        if (menu.querySelector("[data-filtre-recherche]")) return;
        if (menu.querySelector("input[type=date]")) focaliseALOuvertureDuMenu(menu, "input[type=date]", false);
      });
    });
  }

  function estFiltre(formulaire) {
    return formulaire && formulaire.matches("[data-filtres-liste]");
  }

  var ecouteursInstalles = false;

  function init() {
    initialiseFormulaires();
    // Créée dès le chargement : une zone aria-live insérée en même temps que son texte n'est pas lue.
    if (document.querySelector("[data-filtres-liste]")) zoneAnnonce();
    if (ecouteursInstalles) return;
    ecouteursInstalles = true;
    document.addEventListener("submit", function(evenement) {
      if (!estFiltre(evenement.target)) return;
      evenement.preventDefault();
      annuleSaisieEnAttente();
      actualise(urlFiltree(evenement.target), false);
    });
    document.addEventListener("input", function(evenement) {
      var champ = evenement.target;
      if (!estFiltre(champ.form) || !champ.matches("input[type=search]")) return;
      annuleSaisieEnAttente();
      saisieEnAttente = setTimeout(function() {
        saisieEnAttente = null;
        actualise(urlFiltree(champ.form), false, true);
      }, DELAI_SAISIE);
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
      annuleSaisieEnAttente();
      actualise(lien.href, true);
    });
    adresseAffichee = adresseSansAncre();
    window.addEventListener("popstate", rechargeSiAdresseChangee);
    fermeMenusAuClicExterieur();
    fermeMenuAvecEchap();
    focaliseLeBoutonCliqueDuFiltre();
    fermeMenuQuandLeFocusEnSort();
  }

  if (typeof module !== "undefined") { module.exports = { init }; }
  else { document.addEventListener("DOMContentLoaded", init); }
})();

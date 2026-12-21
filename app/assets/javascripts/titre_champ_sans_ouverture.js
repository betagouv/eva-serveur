(function() {
  /** Un clic sur le titre d'un select remplacé par select2 ouvre la liste
   * native du select caché, et sur celui d'un champ fichier ouvre les fichiers
   * de l'ordinateur. Le titre ne fait plus que donner le focus au champ.
   */
  function champVisible(champ) {
    if (champ.matches("select.select2-hidden-accessible")) {
      var select2 = $(champ).data("select2");
      return select2 && select2.$container[0].querySelector(".select2-selection");
    }
    if (champ.matches("input[type=file]")) { return champ; }
    return null;
  }

  function empecheOuvertureParTitre(racine) {
    racine.addEventListener("click", function(evenement) {
      var titre = evenement.target.closest && evenement.target.closest("label");
      if (!titre || !titre.control || titre.control.contains(evenement.target)) { return; }

      var cible = champVisible(titre.control);
      if (!cible) { return; }

      evenement.preventDefault();
      cible.focus();
    });
  }

  if (typeof module !== "undefined") { module.exports = { empecheOuvertureParTitre }; }
  else { empecheOuvertureParTitre(document); }
})();

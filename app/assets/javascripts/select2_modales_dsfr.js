(function() {
  /** activeadmin_addons transforme tous les select en select2. Sa liste
   * déroulante est ajoutée en dernier enfant de body, hors de la modale.
   * Une modale DSFR ouverte rend inert tout ce qui est hors d'elle :
   * la recherche et le clavier ne marchent plus. On réinitialise ces select2 avec la modale
   * comme conteneur de la liste.
   */
  function rattacheSelect2AuxModales() {
    $(".fr-modal select.select2-hidden-accessible").each(function(_index, select) {
      var $select = $(select);
      $select.select2("destroy");
      $select.select2({
        allowClear: true,
        dropdownParent: $select.closest(".fr-modal")
      });
    });
  }

  if (typeof module !== "undefined") { module.exports = { rattacheSelect2AuxModales }; }
  else { $(rattacheSelect2AuxModales); }
})();

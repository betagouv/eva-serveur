function afficheRecherche(boutonAjout, formulaireRecherche, initAutocomplete) {
  boutonAjout.click(function () {
    boutonAjout.hide()
    formulaireRecherche.show()
    initAutocomplete();
  });
}

function initialiseAutocomplete(options) {
  const {
      focus,
      element,
      id,
      name,
      defaultValue,
      minLength,
      showAllValues = false,
      placeholder,
      source,
      templates,
      onConfirm,
      cleAide = 'recherche_compte.assistive_hint'
  } = options;

  accessibleAutocomplete({
    element: element,
    id: id,
    name: name,
    defaultValue: defaultValue || '',
    showAllValues: showAllValues,
    autoselect: false,
    displayMenu: 'overlay',
    inputClasses: 'fr-input',
    minLength: minLength,
    placeholder: placeholder,
    source: source,
    templates: {
      inputValue: (reponse) => {
          if (typeof reponse == 'string') { // quand defaultValue contient une string non vide
              return reponse;
          }
          return templates.inputValue(reponse);
      },
      suggestion: (reponse) => {
        if (typeof reponse == 'string') { // quand defaultValue contient une string non vide
          return reponse;
        }
        else {
            return templates.suggestion(reponse);
        }
      }
    },
    onConfirm: onConfirm,
    tNoResults: () => I18n.t('recherche_compte.no_results'),
    tStatusNoResults: () => I18n.t('recherche_compte.no_results'),
    tStatusSelectedOption: (selectedOption, length, index) => `${selectedOption} ${index + 1} sur ${length} est sélectionné`,
    tAssistiveHint: () => I18n.t(cleAide),
    tStatusQueryTooShort: (minQueryLength) => I18n.t('recherche_compte.saisie_trop_courte', { count: minQueryLength }),
    tStatusResults: (length, contentSelectedOption) => {
        const words = {
            result: (length === 1) ? 'résultat' : 'résultats',
            is: (length === 1) ? 'disponible' : 'disponibles'
        };
        return `${length} ${words.result} ${words.is}. ${contentSelectedOption}`;
    }
  });

  const input = element.querySelector("input");
  input.type = 'search';

  // Une liste qui défile peut recevoir le focus au Tab, puis elle est masquée et le focus se perd.
  element.querySelector("[role=listbox]")?.setAttribute("tabindex", "-1");

  if (focus) {
    input.focus();
  }
}

// Pour les tests
if (typeof module !== "undefined") module.exports = { initialiseAutocomplete };

# Options déclarées sur une page ActiveAdmin (ex. `show titre_dans_le_contenu: true`).
# ActiveAdmin range celles de new, create, edit et update sous le formulaire (`form`).
module ActiveAdmin
  module Views
    module TitleBarOverride
      class OptionsPage
        ACTIONS_FORMULAIRE = %w[new create edit update].freeze

        def initialize(config, action)
          @config = config
          @action = action
        end

        def option(nom)
          presenter = @config.try(:get_page_presenter, type_de_page)
          presenter && presenter[nom]
        end

        def titre_dans_le_contenu?(vue)
          valeur = option(:titre_dans_le_contenu)
          valeur = vue.instance_exec(&valeur) if valeur.is_a?(Proc)
          valeur ? true : false
        end

        private

        def type_de_page
          ACTIONS_FORMULAIRE.include?(@action) ? :form : @action.to_sym
        end
      end
    end
  end
end

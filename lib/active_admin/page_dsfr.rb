# Une liste dont le contenu est sorti d'ActiveAdmin (ADR 0004) est une vue ERB placée dans
# app/views/admin/<ressource>/. Son contrôleur pose @page_dsfr : ActiveAdmin l'encadre alors
# de son layout, avec sa barre de titre et sa sidebar (gestion, filtres), comme ses propres
# pages.

module ActiveAdmin
  module PageDsfr
    module Controleur
      private

      def determine_active_admin_layout
        @page_dsfr ? "active_admin" : super
      end
    end

    # Dans ActiveAdmin.register : la liste est rendue par la vue ERB de la ressource.
    module Dsl
      def liste_dsfr
        # La barre de filtres de la vue affiche déjà les filtres appliqués en tags
        config.current_filters = false

        controller do
          # Pour les compteurs des scopes (admin/_scopes), comme dans le template d'index d'AA
          helper_method :collection_before_scope

          before_action(only: :index) do
            @page_title = active_admin_config.plural_resource_label
            @page_dsfr = true
          end
        end
      end

      # Filtre Statistiques des listes de structures, réservé au superadmin : chaque statut
      # d'activité est un scope ActiveAdmin, choisi par les boutons radio de la barre de filtres.
      def filtre_statistiques_structures
        superadmin = -> { current_compte.superadmin? }
        scope :all, default: true, if: superadmin
        Structures::StatutsActivite::STATUTS.each do |statut|
          scope statut, if: superadmin do |structures|
            structures.where(id: statuts_activite.ids(statut))
          end
        end
        controleur_statistiques_structures
      end

      def controleur_statistiques_structures
        controller do
          helper_method :options_statistiques

          def statuts_activite
            @statuts_activite ||= Structures::StatutsActivite.new
          end

          def options_statistiques
            active_admin_config.scopes.map do |scope|
              libelle = I18n.t("admin.structures.filtres.statistiques.#{scope.id}")
              nombre = scope_chain(scope, collection_before_scope).unscope(:select, :group)
                                                          .count("DISTINCT structures.id")
              [ "#{libelle} (#{nombre})", scope.id ]
            end
          end
        end
      end

      # Le bouton de création quitte l'encart de gestion de la barre latérale pour la droite
      # du titre de la liste, en bouton primaire.
      def bouton_nouveau_dans_titre(cle_libelle)
        config.remove_action_item(:new)
        config.bouton_nouveau_dans_titre = cle_libelle
      end

      # Contenu affiché à droite du titre de la liste, avant l'éventuel bouton de création
      def contenu_dans_titre(&bloc)
        config.contenu_dans_titre = bloc
      end
    end

    module Ressource
      attr_accessor :bouton_nouveau_dans_titre, :contenu_dans_titre
    end
  end
end

ActiveSupport.on_load(:active_admin_controller) do
  prepend ActiveAdmin::PageDsfr::Controleur if self == ActiveAdmin::BaseController
end

unless ActiveAdmin::Resource.ancestors.include?(ActiveAdmin::PageDsfr::Ressource)
  ActiveAdmin::Resource.include(ActiveAdmin::PageDsfr::Ressource)
end

unless ActiveAdmin::ResourceDSL.ancestors.include?(ActiveAdmin::PageDsfr::Dsl)
  ActiveAdmin::ResourceDSL.prepend(ActiveAdmin::PageDsfr::Dsl)
end

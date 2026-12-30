require_relative "title_bar_override/options_page"

# Les action_items sont affichés dans l'encart de gestion de la barre latérale
# (voir ActiveAdmin::ActionsItemsSidebar) : on ne les génère plus dans la barre de titre,
# sauf le contenu d'une liste déclarée avec contenu_dans_titre, suivi du bouton de création
# d'une liste déclarée avec bouton_nouveau_dans_titre.

module ActiveAdmin
  module Views
    module TitleBarOverride
      # Une page déclarée avec l'option fil_ariane_dsfr (ex. `show fil_ariane_dsfr: proc { ... }`)
      # affiche ce fil d'Ariane DSFR, précédé de "Accueil", à la place du fil d'Ariane
      # et du titre d'ActiveAdmin, au-dessus du contenu et de la barre latérale.
      # Une page déclarée avec titre_dans_le_contenu: true (ex. `show titre_dans_le_contenu: true`,
      # `form titre_dans_le_contenu: true` pour new et edit) écrit son propre titre :
      # elle garde le fil d'Ariane par défaut, sans le titre d'ActiveAdmin.
      # Avec un proc (ex. `titre_dans_le_contenu: proc { ... }`),
      # seules les pages où il renvoie vrai ont ce comportement.
      # Le tableau de bord n'a pas de fil d'Ariane : sa barre de titre est alors vide.
      # Une page déclarée avec apres_titre: proc { ... } garde le titre d'ActiveAdmin et affiche
      # le contenu renvoyé par le proc à sa droite.
      # Le titre de l'onglet du navigateur ne change pas.
      def build(title, action_items)
        titre_dans_le_contenu = options_page.titre_dans_le_contenu?(self)
        return if titre_dans_le_contenu && tableau_de_bord?

        liens = liens_fil_ariane_dsfr
        liens ||= liens_fil_ariane_par_defaut(title) if titre_dans_le_contenu
        return super unless liens

        self.id = "title_bar"
        rendre_fil_ariane(liens)
      end

      private

      def build_title_tag
        apres_titre = options_page.option(:apres_titre)
        return h1(@title, id: "page_title") unless apres_titre

        h1(id: "page_title") do
          text_node "#{@title} "
          text_node helpers.instance_exec(&apres_titre)
        end
      end

      def build_breadcrumb(_separator = nil)
        return if tableau_de_bord?

        rendre_fil_ariane(liens_fil_ariane_par_defaut)
      end

      def rendre_fil_ariane(liens)
        liens = [ [ I18n.t("active_admin.fil_ariane.accueil"), helpers.admin_root_path ], *liens ]
        text_node(helpers.dsfr_breadcrumbs do |fil|
          liens.each { |libelle, url| fil.with_breadcrumb(label: libelle, href: url) }
        end)
      end

      # Pages parentes calculées par ActiveAdmin, sans son lien "admin" (remplacé par "Accueil").
      # breadcrumb_links les renvoie sous forme de balises <a> : on en extrait le texte et le href,
      # attendus par le composant DSFR. Couvert par spec/features/admin/fil_ariane_spec.rb.
      def liens_fil_ariane_par_defaut(titre = @title)
        parents = breadcrumb_links.drop(1).map do |lien|
          noeud = Nokogiri::HTML.fragment(lien.to_s)
          lien_a = noeud.at_css("a")
          [ noeud.text, lien_a && lien_a["href"] ]
        end
        [ *parents, [ titre ] ]
      end

      def tableau_de_bord?
        controller.is_a?(Admin::DashboardController)
      end

      def liens_fil_ariane_dsfr
        fil_ariane = options_page.option(:fil_ariane_dsfr)
        fil_ariane && instance_exec(&fil_ariane)
      end

      def options_page
        @options_page ||= OptionsPage.new(active_admin_config, controller.action_name)
      end

      def build_titlebar_right
        contenus = [ contenu_dans_titre, bouton_nouveau ].compact_blank
        return if contenus.empty?

        div(id: "titlebar_right") do
          div(class: "titlebar-actions") { text_node helpers.safe_join(contenus) }
        end
      end

      def bouton_nouveau
        cle_libelle = cle_bouton_nouveau
        return unless cle_libelle

        helpers.render(BoutonDsfrComponent.new(helpers.new_resource_path, tag: :a, size: :sm)
                                          .with_content(I18n.t(cle_libelle)))
      end

      def contenu_dans_titre
        bloc = active_admin_config.try(:contenu_dans_titre)
        return unless bloc && controller.action_name == "index"

        helpers.instance_exec(&bloc)
      end

      def cle_bouton_nouveau
        cle_libelle = active_admin_config.try(:bouton_nouveau_dans_titre)
        return unless cle_libelle && controller.action_name == "index"

        cle_libelle if helpers.authorized?(:create, active_admin_config.resource_class)
      end
    end
  end
end

unless ActiveAdmin::Views::TitleBar.ancestors.include?(ActiveAdmin::Views::TitleBarOverride)
  ActiveAdmin::Views::TitleBar.prepend(ActiveAdmin::Views::TitleBarOverride)
end

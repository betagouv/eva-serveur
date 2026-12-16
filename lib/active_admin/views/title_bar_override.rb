# Les action_items sont affichés dans l'encart de gestion de la barre latérale
# (voir ActiveAdmin::ActionsItemsSidebar) : on ne les génère plus dans la barre de titre,
# sauf le contenu d'une liste déclarée avec contenu_dans_titre, suivi du bouton de création
# d'une liste déclarée avec bouton_nouveau_dans_titre.

module ActiveAdmin
  module Views
    module TitleBarOverride
      # Une page déclarée avec l'option fil_ariane_dsfr (ex. `show fil_ariane_dsfr: proc { ... }`)
      # affiche ce fil d'Ariane DSFR, précédé de "Accueil", à la place du fil d'Ariane
      # et du titre d'ActiveAdmin, au-dessus du contenu et de la barre latérale
      def build(title, action_items)
        liens = liens_fil_ariane_dsfr
        return super unless liens

        self.id = "title_bar"
        rendre_fil_ariane(liens)
      end

      private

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
      def liens_fil_ariane_par_defaut
        parents = breadcrumb_links.drop(1).map do |lien|
          noeud = Nokogiri::HTML.fragment(lien.to_s)
          lien_a = noeud.at_css("a")
          [ noeud.text, lien_a && lien_a["href"] ]
        end
        [ *parents, [ @title ] ]
      end

      def tableau_de_bord?
        controller.is_a?(Admin::DashboardController)
      end

      def liens_fil_ariane_dsfr
        presenter = active_admin_config.try(:get_page_presenter, controller.action_name)
        fil_ariane = presenter && presenter[:fil_ariane_dsfr]
        fil_ariane && instance_exec(&fil_ariane)
      end

      def build_titlebar_right
        contenus = [ contenu_dans_titre, bouton_nouveau ].compact_blank
        return if contenus.empty?

        div(id: "titlebar_right") { text_node helpers.safe_join(contenus) }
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

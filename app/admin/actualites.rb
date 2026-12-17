ActiveAdmin.register Actualite do
  liste_dsfr
  bouton_nouveau_dans_titre "active_admin.resources.actualite.new_model"

  permit_params :titre, :contenu, :categorie, :illustration

  config.filters = false
  config.per_page = 12

  includes illustration_attachment: :blob

  config.sort_order = "created_at_desc"

  controller do
    helper_method :filtres_actifs

    def filtres_actifs
      @filtres_actifs ||= Actualites::FiltresActifs.new(params[:q]&.to_unsafe_h).filtres
    end
  end

  form do |f|
    f.semantic_errors
    f.inputs do
      f.input :illustration, as: :file
      f.input :titre
      f.input :contenu
      f.input :categorie
    end
    f.actions do
      f.action :submit
      annulation_formulaire(f)
    end
  end

  show titre_dans_le_contenu: true do
    render partial: "show"
  end

  sidebar :details_actualite, class: "details-actualite annule-panel", only: :show

  sidebar :autres_actualites, class: "autres-actualites", only: :show do
    render partial: "autres_actualites_sidebar",
           locals: { autres_actualites: actualite.recentes_sauf_moi(3) }
  end
end

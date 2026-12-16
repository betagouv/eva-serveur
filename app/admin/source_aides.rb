ActiveAdmin.register SourceAide do
  liste_dsfr
  bouton_nouveau_dans_titre "admin.source_aides.titre.nouvelle"

  permit_params :titre, :description, :url, :categorie, :type_document, :position

  config.filters = false

  controller do
    helper_method :filtres_actifs

    def filtres_actifs
      @filtres_actifs ||= SourceAides::FiltresActifs.new(params[:q]&.to_unsafe_h).filtres
    end
  end
end

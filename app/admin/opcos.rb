ActiveAdmin.register Opco do
  liste_dsfr
  bouton_nouveau_dans_titre "admin.opcos.titre.nouveau"

  permit_params :nom, :financeur, :logo, :telephone, :url, :email, :url_contact,
                :visuel_offre_services, :supprimer_visuel_offre_services, :url_offre_services,
                :idcc_texte,
                opco_parcours_types_attributes: [
                  :id, :parcours_type_id, :_destroy
                ]

  config.filters = false

  controller do
    helper_method :filtres_actifs

    def filtres_actifs
      @filtres_actifs ||= Opcos::FiltresActifs.new(params[:q]&.to_unsafe_h).filtres
    end
  end

  includes logo_attachment: :blob

  show do
    render partial: "show"
  end

  form partial: "form"
end

ActiveAdmin.register ParcoursType do
  liste_dsfr
  bouton_nouveau_dans_titre "admin.parcours_type.titre.nouveau"

  permit_params :libelle, :actif, :position, :nom_technique,
                :duree_moyenne, :description, :type_de_programme,
                situations_configurations_attributes: %i[id situation_id questionnaire_id _destroy]

  config.filters = false

  controller do
    helper_method :filtres_actifs

    def filtres_actifs
      @filtres_actifs ||= ParcoursTypes::FiltresActifs.new(params[:q]&.to_unsafe_h).filtres
    end
  end

  form partial: "form"

  show do
    render partial: "show"
  end
end

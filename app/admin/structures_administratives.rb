ActiveAdmin.register StructureAdministrative do
  liste_dsfr
  bouton_nouveau_dans_titre "admin.structures.titre.nouvelle"

  config.sort_order = "created_at_desc"

  permit_params :nom, :parent_id, :siret, :usage

  config.filters = false

  show do
    render partial: "admin/structures/show", locals: { structure: resource }
  end

  form partial: "form"

  controller do
    before_action :trouve_campagnes, only: :show
    helper_method :filtres_actifs

    def filtres_actifs
      @filtres_actifs ||= Structures::FiltresActifs.new(params[:q]&.to_unsafe_h).filtres
    end

    def trouve_campagnes
      @campagnes = Campagne.de_la_structure(resource)
    end

    def create
      @structure_administrative = StructureAdministrative.new(
          permitted_params[:structure_administrative]
        )
      @structure_administrative.current_ability = current_ability

      if @structure_administrative.save
        redirect_to admin_structure_administrative_path(@structure_administrative)
      else
        render :new
      end
    end

    def update
      @structure_administrative = resource
      @structure_administrative.current_ability = current_ability

      if @structure_administrative.update(permitted_params[:structure_administrative])
        redirect_to admin_structure_administrative_path(@structure_administrative)
      else
        render :edit
      end
    end
  end
end

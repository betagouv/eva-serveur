ActiveAdmin.register_page "Comparaison" do
  menu false

  content title: proc { I18n.t("admin.comparaison.titre") } do
    if !comparaison.valid?
      flash[:error] = I18n.t("admin.comparaison.errors.limite_evaluations")
      redirect_to admin_beneficiaire_path(beneficiaire)
    end

    render partial: "show", locals: { comparaison: comparaison, beneficiaire: beneficiaire }
  end

  page_action :download_pdf, method: :get do
    html_content = String.new(render_to_string(
      template: "admin/comparaison/pdf",
      layout: "application",
      locals: { comparaison: comparaison, beneficiaire: beneficiaire, structure: structure }
    ))

    demarre_generation_pdf(html_content, "#{beneficiaire.nom.parameterize}.pdf")
  end

  controller do
    include PdfGenerationResponder

    before_action :verifie_evaluations_accessibles

    helper_method :comparaison, :structure, :beneficiaire

    def evaluations
      @evaluations ||= EvaluationEva.accessible_by(current_ability)
                                    .where(id: params[:evaluation_ids])
                                    .includes(campagne: { situations_configurations: :situation })
    end

    def comparaison
      @comparaison ||= begin
        ComparaisonEvaluations.new(evaluations)
      end
    end

    def structure
      compte_id = Campagne.joins(:evaluations)
                         .where(evaluations: evaluations)
                         .select(:compte_id)
      structure_id = Compte.where(id: compte_id)
                           .select(:structure_id)
      Structure.find structure_id
    end

    def beneficiaire
      @beneficiaire ||= Beneficiaire.find(evaluations.pick(:beneficiaire_id))
    end

    private

    def verifie_evaluations_accessibles
      raise ActiveRecord::RecordNotFound if evaluations.empty?
    end
  end
end

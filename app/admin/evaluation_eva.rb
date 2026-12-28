ActiveAdmin.register EvaluationEva do
  permit_params :campagne_id, :nom, :beneficiaire_id, :statut, :responsable_suivi_id

  includes :beneficiaire, :donnee_sociodemographique,
           campagne: [ :parcours_type, compte: [ :structure ] ]

  liste_dsfr

  config.sort_order = "created_at_desc"

  order_by(:statut_suivi) do |clause|
    sens_de_tri = clause.order == "desc" ? "ASC" : "DESC"
    "#{EvaluationsEva::StatutSuivi.sql_ordre_de_tri} #{sens_de_tri}"
  end

  config.filters = false
  config.remove_action_item(:new)
  config.remove_action_item(:telechargement_xls)

  scope proc { I18n.t("activerecord.scopes.evaluation_eva.all") }, :all, default: true

  scope proc {
    render(PastilleComponent.new(
      couleur: "alerte",
      etiquette: I18n.t("components.pastille.illettrisme_potentiel")
    ))
  }, :illettrisme_potentiel

  show fil_ariane_dsfr: proc {
    [
      [ EvaluationEva.model_name.human(count: 2), admin_evaluations_eva_path ],
      [ resource.beneficiaire.nom ]
    ]
  } do
    params[:parties_selectionnees] =
      FabriqueRestitution.initialise_selection(resource,
                                               params[:parties_selectionnees])
    render partial: "show"
  end

  index download_links: -> { params[:action] == "show" ? %i[pdf] : %i[xls] }

  form partial: "form"

  # prepend : passe devant "Gestion", elle-meme ajoutée en tête par ActionsItemsSidebar
  config.sidebar_sections.prepend(
    ActiveAdmin::SidebarSection.new(:details_evaluation, only: :show, class: "fr-mb-2w") do
      render DetailsEvaluationComponent.new(evaluation: resource)
    end
  )

  sidebar :accompagnement, only: :show, class: "fr-mb-2w" do
    h3 EvaluationEva.human_attribute_name(:responsable_suivi),
       class: "fr-text--sm fr-text--bold fr-mb-0 accompagnement__titre"
    if resource.responsable_suivi.present?
      render(TagComponent.new(libelle: resource.responsable_suivi.display_name,
                              supprimable: can?(:supprimer_responsable_suivi, Evaluation),
                              url: supprimer_responsable_suivi_admin_evaluation_eva_path(resource),
                              taille: :sm,
                              data: { affiche_apres_suppression: "ajout-responsable-suivi" }))
    elsif cannot?(:ajouter_responsable_suivi, Evaluation)
      para I18n.t("admin.evaluations_eva.aucun_responsable_suivi"),
           class: "fr-text--sm fr-mb-0 accompagnement__aucun-responsable"
    end
    if can?(:ajouter_responsable_suivi, Evaluation)
      attributs = { id: "ajout-responsable-suivi", class: "ajout-responsable-suivi" }
      attributs[:hidden] = "hidden" if resource.responsable_suivi.present?
      div(**attributs) { render "admin/evaluations_eva/recherche_responsable_suivi" }
    end
    render "admin/evaluations_eva/commentaire"
  end

  sidebar :menu, class: "menu-sidebar fr-mb-2w", only: :show do
    render "menu_sidebar"
  end

  action_item :exporter, only: :show do
    render BoutonDsfrComponent.new(
      admin_evaluation_eva_path(resource, format: :pdf,
                                          parties_selectionnees: params[:parties_selectionnees]),
      tag: :telechargement,
      type: :primary,
      size: :sm,
      class: "js-export-pdf"
    ).with_content(I18n.t("admin.evaluations_eva.action_items.exporter"))
  end

  member_action :supprimer_responsable_suivi, method: :patch do
    resource.update(responsable_suivi: nil)
    head :no_content
  end

  xls(i18n_scope: %i[active_admin xls evaluation_eva], header_format: { weight: :bold }) do
    whitelist
    column("structure") { |evaluation| evaluation.campagne&.structure&.nom }
    column(:campagne) { |evaluation| evaluation.campagne&.libelle }
    column(:debutee_le) { |evaluation| I18n.l(evaluation.debutee_le, format: :sans_heure) }
    column("nom_beneficiaire") { |evaluation| evaluation.beneficiaire.nom }
    column("code_beneficiaire") { |evaluation| evaluation.beneficiaire.code_beneficiaire }
    column("age") { |evaluation| evaluation.donnee_sociodemographique&.age }
    column("genre") { |evaluation| trad_sociodemographique(evaluation, :genre) }
    column("langue_maternelle") { |e| trad_sociodemographique(e, :langue_maternelle) }
    column("lieu_scolarite") { |e| trad_sociodemographique(e, :lieu_scolarite) }
    column("dernier_niveau_etude") { |e| trad_sociodemographique(e, :dernier_niveau_etude) }
    column("derniere_situation") { |e| trad_sociodemographique(e, :derniere_situation) }
    column("vue") { |e| trad_sociodemographique(e, :vue) }
    column("entendre") { |e| trad_sociodemographique(e, :entendre) }
    column("trouble_dys") { |e| trad_sociodemographique(e, :trouble_dys) }
    column("difficultes_informatique") { |e|
      trad_sociodemographique(e, :difficultes_informatique) }
    column(:completude) do |evaluation|
      I18n.t(evaluation.completude, scope: "activerecord.attributes.evaluation")
    end
    column(:synthese_competences_de_base) { |e| trad_niveau(e, :synthese_competences_de_base) }
    column(:niveau_cefr) { |evaluation| trad_niveau(evaluation, :niveau_cefr) }
    column(:niveau_cnef) { |evaluation| trad_niveau(evaluation, :niveau_cnef) }
    column(:niveau_anlci_litteratie) { |e| trad_niveau(e, :niveau_anlci_litteratie) }
    column(:niveau_anlci_numeratie) { |e| trad_niveau(e, :niveau_anlci_numeratie) }
    column(:positionnement_niveau_litteratie) { |e|
      trad_niveau(e, :positionnement_niveau_litteratie) }
    column(:positionnement_niveau_numeratie) { |e|
      trad_niveau(e, :positionnement_niveau_numeratie) }
    column("reponses_redaction") do |evaluation|
      evaluation.redactions
        &.map
        &.with_index(1) { |reponse, index|
          I18n.t("active_admin.xls.evaluation_eva.redaction", index: index, reponse: reponse)
        }
        &.join("\n-----\n")
    end

    before_filter do |sheet|
      xls_configuration = Admin::Evaluations::XlsConfiguration.new
      xls_configuration.appliquer_limite!(sheet: sheet, collection: @collection)
    end
  end

  member_action :mise_en_action, method: :put do
    if params[:mise_en_action_effectuee] == MiseEnAction::REPONSE_PAS_ENCORE
      # On ne peut pas répondre "Pas encore" si l'option n'est pas activée
      # Supprimer cette verification une fois l'ensemble de la feature livrée.
      next head :unprocessable_content unless MiseEnAction.pas_encore_actif?

      enregistre_mise_en_action(nil)
      head :no_content
    else
      enregistre_mise_en_action(params[:mise_en_action_effectuee] == "true")
    end
  end


  member_action :ajouter_responsable_suivi, method: :post do
    responsable = Compte.find_by(id: params["responsable_suivi_id"])
    resource.update(responsable_suivi: responsable) if responsable.present?
    redirect_to admin_evaluation_eva_path(resource)
  end

  member_action :renseigner_commentaire, method: :patch do
    resource.update(commentaire: params.dig(:evaluation_eva, :commentaire))
    redirect_to admin_evaluation_eva_path(resource)
  end

  member_action :renseigner_qualification, method: :patch do
    mise_en_action = resource.mise_en_action
    if mise_en_action.qualifie(params[:effectuee], params[:qualification],
                               params[:precision_autre])
      render json: { qualification: mise_en_action.libelle_qualification,
                     repondue_le: mise_en_action.libelle_repondue_le(resource) }
    else
      render json: { erreur: mise_en_action.errors.first.message },
             status: :unprocessable_content
    end
  end

  member_action :renseigner_date_revue, method: :patch do
    mise_en_action = resource.mise_en_action
    if mise_en_action.reporte_dans(params[:choix_date_revue], params[:date_revue])
      render json: { relance_prevue: mise_en_action.libelle_relance_prevue,
                     repondue_le: mise_en_action.libelle_repondue_le(resource) }
    else
      render json: { erreur: mise_en_action.errors.first&.message },
             status: :unprocessable_content
    end
  end

  controller do
    include Fichier
    include PdfGenerationResponder
    include Admin::DashboardHelper
    include Admin::EvaluationHelper

    helper_method :restitution_globale, :completude, :parties, :prise_en_main?, :bienvenue,
                  :cafe_de_la_place, :place_du_marche,
                  :statistiques, :mes_avec_redaction_de_notes,
                  :campagnes_accessibles, :beneficiaires_possibles, :trad_niveau,
                  :trad_sociodemographique,
                  :campagne_avec_competences_transversales?,
                  :responsables_suivi_possibles, :campagne_avec_positionnement?,
                  :structure, :filtres_actifs, :onglets_evaluations,
                  :filtre_selectionne, :filtre_structure?,

    def show
      show! do |format|
        format.html
        format.pdf { render_pdf }
      end
    end

    def render_pdf
      html_content = String.new(render_to_string(
        template: "admin/evaluations_eva/show",
        layout: "application",
        locals: { resource: resource }
      ))

      nom = nom_fichier(resource.debutee_le, resource.beneficiaire.nom, "pdf")
      demarre_generation_pdf(html_content, nom)
    end

    before_action only: :show do
      if resource.anonyme?
        flash.now[:evaluation_anonyme] = t("admin.evaluations.evaluation_anonyme")
      end
    end

    def structure
      current_compte.structure
    end

    def filtres_actifs
      @filtres_actifs ||= EvaluationsEva::FiltresActifs.new(
        params[:q]&.to_unsafe_h,
        **EvaluationsEva::FiltresActifs::CLES_FILTRES_PAR_ID.keys.to_h { [ it, relation_filtre(it) ] }
      ).filtres
    end

    def onglets_evaluations
      OngletsEnDifficulte.new(scope_en_difficulte: "illettrisme_potentiel",
                              traductions: "admin.evaluations_eva.onglets",
                              cle_nombre: "nombre_evaluations",
                              scope_courant: current_scope.id,
                              nombre: ->(scope) { nombre_evaluations(scope) },
                              url: ->(scope) { url_onglet(scope) }).onglets
    end

    def nombre_evaluations(id_scope)
      scope = active_admin_config.get_scope_by_id(id_scope)
      total = collection.total_count
      return total if current_scope == scope

      scope_chain(scope, collection_before_scope).count
    end

    def url_onglet(scope)
      admin_evaluations_eva_path(request.query_parameters.except("page", "scope", "commit")
                                                         .merge("scope" => scope).compact)
    end

    def filtre_selectionne(type)
      id = params.dig(:q, EvaluationsEva::FiltresActifs::CLES_FILTRES_PAR_ID.fetch(type))
      relation_filtre(type).find_by(id: id) if id.present?
    end

    def filtre_structure?
      current_compte.anlci? || current_compte.administratif?
    end

    private

    def relation_filtre(type)
      case type
      when :structures then structures_filtrables
      when :campagnes then Campagne.accessible_by(current_ability)
      when :responsables then Compte.accessible_by(current_ability)
      end
    end

    def structures_filtrables
      filtre_structure? ? Structure.accessible_by(current_ability) : Structure.none
    end

    # "Modifier la réponse" remplace la déclaration en cours plutôt que de l'écraser
    def enregistre_mise_en_action(effectuee)
      resource.enregistre_mise_en_action(effectuee,
                                         compte: current_compte,
                                         modification: params[:modification] == "true")
    end

    def find_resource
      scoped_collection.where(id: params[:id])
                       .includes(campagne: { situations_configurations: :situation })
                       .first!
    end

    def statistiques
      @statistiques ||= StatistiquesEvaluation.new(resource)
    end

    def restitution_globale
      @restitution_globale ||=
        FabriqueRestitution.restitution_globale(resource, params[:parties_selectionnees])
    end

    def completude
      @completude ||= Restitution::Eva::Completude.new(resource, restitution_globale.restitutions)
    end

    def trad_niveau(evaluation, interpretation)
      scope = "activerecord.attributes.evaluation_eva.interpretations"
      niveau = evaluation.send(interpretation)
      t("#{interpretation}.#{niveau}", scope: scope) if niveau.present?
    end

    def trad_sociodemographique(evaluation, attribut)
      scope = "activerecord.attributes.donnee_sociodemographique"
      valeur = evaluation.donnee_sociodemographique&.public_send(attribut)
      t(valeur, scope: [ scope, attribut ]) if valeur.present?
    end

    def mes_avec_redaction_de_notes
      @mes_avec_redaction_de_notes ||= restitution_globale.restitutions.select do |restitution|
        %w[questions livraison].include?(restitution.situation.nom_technique) &&
          !restitution.questions_redaction.empty?
      end
    end

    def campagne_avec_competences_transversales?
      resource.campagne.avec_competences_transversales?
    end

    def campagne_avec_positionnement?(competence)
      resource.campagne.avec_positionnement?(competence)
    end

    def prise_en_main?
      restitution_globale.selectionne_derniere_restitution(Situation::PLAN_DE_LA_VILLE)&.termine?
    end

    def bienvenue
      restitution_globale.selectionne_derniere_restitution(Situation::BIENVENUE)
    end

    def cafe_de_la_place
      restitution_globale.selectionne_derniere_restitution(Situation::CAFE_DE_LA_PLACE)
    end

    def place_du_marche
      restitution_globale.selectionne_derniere_restitution(Situation::PLACE_DU_MARCHE)
    end

    def parties
      Partie.where(evaluation_id: resource).includes(:situation).order(:created_at)
    end

    def campagnes_accessibles
      @campagnes_accessibles ||= Campagne.accessible_by(current_ability)
    end

    def responsables_suivi_possibles
      @responsables_suivi_possibles ||= resource.responsables_suivi
    end

    def beneficiaires_possibles
      @beneficiaires_possibles ||= resource.beneficiaires_possibles
    end
  end
end

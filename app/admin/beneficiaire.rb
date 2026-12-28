ActiveAdmin.register Beneficiaire do
  permit_params :nom

  liste_dsfr
  bouton_nouveau_dans_titre "admin.beneficiaires.titre.nouveau"

  config.filters = false

  config.batch_actions = false

  config.sort_order = "created_at_desc"

  scope :all, default: true
  scope :en_difficulte

  order_by(:statut_suivi) do |clause|
    sens_de_tri = clause.order == "desc" ? "ASC" : "DESC"
    "#{Beneficiaires::StatutSuivi.sql_ordre_de_tri} #{sens_de_tri}"
  end

  collection_action :fusionner, method: :post do
    authorize! :fusionner, Beneficiaire
    beneficiaires = Beneficiaire.where(id: params[:beneficiaire_ids])

    if beneficiaires.size < 2
      redirect_to collection_path, alert: t("admin.beneficiaires.fusion.errors.alert")
      next
    end

    beneficiaire = beneficiaires.par_date_creation_asc.first
    lien = LienBeneficiaires.new(beneficiaire, beneficiaires.sauf_pour(beneficiaire.id))
    lien.call

    redirect_to admin_beneficiaire_path(lien.beneficiaire),
                notice: t("admin.beneficiaires.fusion.success.notice",
                          beneficiaire_nom: lien.beneficiaire.nom)
  end

  collection_action :renseigner_suivi_groupe, method: :post do
    authorize! :renseigner_suivi_groupe, Beneficiaire
    beneficiaire_ids = Array(params[:beneficiaire_ids])
    resultat = Beneficiaires::EnregistreSuiviGroupe.new(
      beneficiaire_ids,
      params[:effectuee],
      params[:qualification].presence,
      params[:precision_autre].presence,
      params[:choix_date_revue].presence,
      params[:date_precise].presence,
      current_compte
    ).call

    if resultat == :effectuee_invalide
      redirect_to collection_path
    else
      redirect_to collection_path,
                  flash: { success: message_suivi_groupe_enregistre(resultat[:succes]) }
    end
  end

  before_action only: :show do
    flash.now[:beneficiaire_anonyme] = t(".beneficiaire_anonyme") if resource.anonyme?
  end

  form do |f|
    f.semantic_errors
    f.inputs do
      f.input :nom
    end
    f.actions do
      f.action :submit
      annulation_formulaire(f)
    end
  end

  show apres_titre: proc { pastille_beneficiaire(resource, [ resource ]) } do
    render partial: "show"
  end

  controller do
    helper_method :filtres_actifs, :campagne_filtree, :structure_filtree, :filtre_structure?,
                  :beneficiaires_selectionnes, :onglets_beneficiaires

    before_action :restitutions_positionnement, only: :show
    before_action :evaluations_diagnostic, only: :show
    before_action :evaluation_suivi, only: :show

    def find_resource
      scoped_collection.includes(
                         evaluations: {
                           campagne: [
                             :situations_configurations,
                             :campagne_compte_autorisations,
                             { compte: :structure }
                           ]
                         }
                       )
                       .where(id: params[:id])
                       .first!
    end

    def scoped_collection
      end_of_association_chain.distinct
    end

    def apply_sorting(beneficiaires)
      super(Beneficiaire.where(id: beneficiaires.select(:id)))
    end

    def restitutions_positionnement
      @restitutions_positionnement ||= evaluations_positionnement.map do |evaluation|
        FabriqueRestitution.restitution_globale(evaluation)
      end
    end

    def evaluations_diagnostic
      @evaluations_diagnostic ||= evaluations_eva_accessibles.diagnostic
                                                             .order(created_at: :desc)
    end

    # La carte "Suivi de l'accompagnement" porte sur la dernière évaluation suivie
    # de la personne : la réponse donnée vaut pour toute sa structure (EVA-1186)
    def evaluation_suivi
      @evaluation_suivi ||= evaluations_eva_accessibles
                              .suivies
                              .order(debutee_le: :desc)
                              .first
    end

    def filtres_actifs
      @filtres_actifs ||= Beneficiaires::FiltresActifs.new(
        params[:q]&.to_unsafe_h, campagnes: campagnes_accessibles,
                                 structures: structures_filtrables
      ).filtres
    end

    def beneficiaires_selectionnes
      @beneficiaires_selectionnes ||= apply_sorting(
        Beneficiaire.accessible_by(current_ability).where(id: params[:selection])
      )
    end

    def onglets_beneficiaires
      OngletsEnDifficulte.new(scope_en_difficulte: "en_difficulte",
                              traductions: "admin.beneficiaires.onglets",
                              cle_nombre: "nombre_beneficiaires",
                              scope_courant: current_scope.id,
                              nombre: ->(scope) { nombre_beneficiaires(scope) },
                              url: ->(scope) { url_onglet(scope) }).onglets
    end

    def campagne_filtree
      @campagne_filtree ||= filtree(campagnes_accessibles, :evaluations_campagne_id_eq)
    end

    def structure_filtree
      @structure_filtree ||= filtree(structures_filtrables,
                                     :evaluations_campagne_compte_structure_id_eq)
    end

    def filtre_structure?
      current_compte.anlci? || current_compte.administratif?
    end

    private

    def nombre_beneficiaires(id_scope)
      scope = active_admin_config.get_scope_by_id(id_scope)
      return collection.total_count if current_scope == scope

      scope_chain(scope, collection_before_scope).count
    end

    def url_onglet(scope)
      parametres = request.query_parameters.except("page", "scope", "commit", "selection")
      admin_beneficiaires_path(parametres.merge("scope" => scope).compact)
    end

    def filtree(relation, cle)
      id = params.dig(:q, cle)
      relation.find_by(id: id) if id.present?
    end

    def campagnes_accessibles
      Campagne.accessible_by(current_ability)
    end

    def structures_filtrables
      filtre_structure? ? Structure.accessible_by(current_ability) : Structure.none
    end

    def message_suivi_groupe_enregistre(nombre)
      cles = "admin.beneficiaires.renseigner_suivi_groupe.success"
      "#{t("#{cles}.titre", count: nombre)}\n#{t("#{cles}.texte")}"
    end

    def evaluations_eva_accessibles
      @evaluations_eva_accessibles ||=
        EvaluationEva.accessible_by(current_ability).where(beneficiaire: resource)
    end

    def evaluations_positionnement
      @evaluations_positionnement ||= evaluations_eva_accessibles.positionnement
                                                                 .order(created_at: :desc)
    end
  end
end

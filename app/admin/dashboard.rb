require "addressable/uri"

ActiveAdmin.register_page "Dashboard" do
  content title: proc { I18n.t("active_admin.dashboard") },
          titre_dans_le_contenu: proc {
            current_compte.validation_en_attente? || current_compte.validation_refusee?
          } do
    if current_compte.utilisateur_opco?
      render partial: "tableau_de_bord_opco", locals: { structure: current_compte.structure }
    elsif current_compte.utilisateur_evapro?
      render partial: "tableau_de_bord_eva_pro",
             locals: eva_pro_locals(
               campagnes: campagnes_entreprise,
               evaluations: evaluations_entreprise,
               cinq_dernieres_evaluations_completes: cinq_dernieres_evaluations_completes,
               compte: current_compte,
               ability: current_ability
             )
    else
      render partial: "tableau_de_bord_eva",
             locals: eva_locals(
               evaluations: evaluations_eva,
               actualites: actualites,
               campagnes: campagnes
             )
    end
  end

  controller do
    include EtapeInscriptionHelper

    helper_method :evaluations_eva, :evaluation_a_suivre, :url_personne_suivante,
      :evaluation_repondue, :illettrisme_potentiel_detecte?, :prise_en_main,
      :campagnes, :campagnes_entreprise, :evaluations_entreprise,
      :cinq_dernieres_evaluations_completes, :comptes_en_attente,
      :actualites, :support

    before_action do
      flash.now[:annonce_generale] = "<span>#{annonce.texte}</span>".html_safe if annonce.present?
      message_incitation_compte_personnel
    end

    before_action :redirige_vers_inscription

    private

    def redirige_vers_inscription
      return unless current_compte.doit_completer_inscription?
      return if current_compte.structure_id.present? && current_compte.etape_inscription_nouveau?

      redirige_vers_etape_inscription(current_compte)
    end

    def annonce
      @annonce ||= AnnonceGenerale.order(created_at: :desc).find_by(afficher: true)
    end

    def message_incitation_compte_personnel
      return unless current_compte.compte_generique?

      lien = new_admin_compte_path(compte: { statut_validation: "acceptee" })
      flash.now[:compte_generique] =
        "<span>#{t('.incitation_creation_compte_personnel', lien: lien)}</span>".html_safe
    end

    def support
      @support ||= Compte.find_by(email: Eva::EMAIL_SUPPORT)
    end

    def evaluations_eva
      @evaluations_eva ||= EvaluationEva
        .accessible_by(current_ability)
        .non_anonymes
        .order(created_at: :desc)
        .includes(:beneficiaire)
        .limit(14)
    end

    # Une seule personne est proposée à la fois : la passer ou lui répondre fait passer
    # à la suivante
    def evaluation_a_suivre
      @evaluation_a_suivre ||= mises_en_action.suivante(
        apres: params[:apres].presence || params[:suivi_enregistre]
      )
    end

    def url_personne_suivante
      return unless evaluation_a_suivre && mises_en_action.plusieurs_a_renseigner?

      admin_dashboard_path(apres: evaluation_a_suivre.id)
    end

    def illettrisme_potentiel_detecte?
      mises_en_action.illettrisme_potentiel_detecte?
    end

    def mises_en_action
      @mises_en_action ||= EvaluationsEva::TableauDeBordMisesEnAction.new(current_ability)
    end

    # Au retour d'une réponse, on remercie le pro en nommant la personne concernée
    def evaluation_repondue
      return if params[:suivi_enregistre].blank?

      @evaluation_repondue ||= EvaluationEva.accessible_by(current_ability)
                                            .non_anonymes
                                            .find_by(id: params[:suivi_enregistre])
    end

    def actualites
      @actualites ||= Actualite.tableau_de_bord(current_ability)
    end

    def campagnes
      @campagnes = Campagne.accessible_by(current_ability).order(created_at: :desc).limit(10)
    end

    def prise_en_main
      @prise_en_main ||= PriseEnMain.new(
        compte: current_compte,
        nombre_campagnes: campagnes.size,
        nombre_evaluations: evaluations_eva.size
      )
    end

    def comptes_en_attente
      @comptes_en_attente ||= Compte.where(
        statut_validation: :en_attente,
        structure_id: current_compte.structure_id
      )
    end

    def campagnes_entreprise
      @campagnes_entreprise ||=
        Campagne.accessible_by(current_ability, :jouer).order(created_at: :desc).limit(10)
    end

    def evaluations_entreprise
      @evaluations_entreprise ||= EvaluationEvapro.accessible_by(current_ability)
                .includes(:beneficiaire, :campagne)
                .order(created_at: :desc)
                .limit(10)
    end

    def cinq_dernieres_evaluations_completes
      @cinq_dernieres_evaluations_completes ||= EvaluationEvapro.accessible_by(current_ability)
                .complete
                .includes(:beneficiaire, :campagne)
                .order(created_at: :desc)
                .limit(5)
    end

    def opco_financeur
      @opco_financeur ||= current_compte.structure&.opco_financeur
    end
  end
end

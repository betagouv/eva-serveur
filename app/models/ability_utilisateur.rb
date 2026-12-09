class AbilityUtilisateur
  include CanCan::Ability
  attr_reader :compte

  DROITS_ACCOMPAGNEMENT = %i[supprimer_responsable_suivi ajouter_responsable_suivi
                             renseigner_commentaire].freeze

  def initialize(compte)
    @compte = compte

    droit_superadmin compte
    droit_campagne compte
    droit_evaluation compte
    droit_beneficiaire compte
    droit_evenement compte
    droit_restitution compte
    droit_compte compte
    droit_structure compte
    droit_actualite compte
    droits_cmr if compte.charge_mission_regionale?
  end

  def droit_campagne(compte)
    if compte.utilisateur_evapro?
      droit_campagne_evapro compte
    else
      droit_campagne_eva compte
      droit_admin_campagne_eva(compte) if compte.admin?
    end
  end

  def can_update_active_pour_campagne?(campagne)
    @compte.au_moins_admin? || campagne.compte_id == @compte.id
  end

  private

  def droit_superadmin(compte)
    can :manage, :all if compte.superadmin?
  end

  def droit_campagne_eva(compte)
    cannot :destroy, Campagne
    can(:destroy, Campagne) { |c| Evaluation.where(campagne: c).empty? }
    can %i[read update autoriser_compte revoquer_compte destroy], Campagne,
compte_id: compte.id
    can %i[create duplique], Campagne if can_create_campagne?(compte)
    cannot :duplique, Campagne if compte.administratif?
    can %i[read], Campagne, campagne_compte_autorisations: { compte_id: compte.id }, privee: true
    return unless compte.validation_acceptee?

    can %i[read], Campagne, campagnes_publique_de_la_structure(compte)
  end

  def droit_admin_campagne_eva(compte)
    can %i[read update autoriser_compte revoquer_compte destroy], Campagne,
      campagnes_de_la_structure(compte)
  end

  def droit_campagne_evapro(compte)
    can %i[jouer], Campagne, campagnes_de_la_structure(compte)
  end

  def droit_evaluation(compte)
    can %i[read download_pdf], ActiveAdmin::Page, name: "Comparaison"
    cannot :create, Evaluation
    if compte.utilisateur_evapro?
      droit_evaluation_class(compte, EvaluationEvapro)
    else
      droit_evaluation_class(compte, EvaluationEva)
      droit_responsable_suivi_eva(compte)
    end
  end

  def droit_evaluation_class(compte, classe_evaluation)
    can %i[read destroy mise_en_action telecharger_attestation], classe_evaluation,
        campagne: { compte_id: compte.id }
    can %i[read mise_en_action telecharger_attestation], classe_evaluation,
        campagne: { campagne_compte_autorisations: { compte_id: compte.id } }
    return if compte.structure_id.blank?

    if compte.validation_acceptee?
      can %i[read mise_en_action renseigner_qualification renseigner_date_revue
              telecharger_attestation],
          classe_evaluation, campagne: campagnes_publique_de_la_structure(compte)
    end

    if compte.admin?
      can %i[read update destroy mise_en_action renseigner_qualification renseigner_date_revue
              telecharger_attestation],
          classe_evaluation, campagne: campagnes_de_la_structure(compte)
    end
  end

  def droit_responsable_suivi_eva(compte)
    can %i[read renseigner_commentaire], EvaluationEva, responsable_suivi_id: compte.id
    can DROITS_ACCOMPAGNEMENT, EvaluationEva, campagne: { compte_id: compte.id }
    can DROITS_ACCOMPAGNEMENT, EvaluationEva,
        campagne: { campagne_compte_autorisations: { compte_id: compte.id } }
    return if compte.structure_id.blank?
    return unless compte.validation_acceptee?

    can DROITS_ACCOMPAGNEMENT, EvaluationEva, campagne: campagnes_publique_de_la_structure(compte)
  end

  def droit_beneficiaire(compte)
    return if compte.utilisateur_evapro?

    cannot(:destroy, Beneficiaire)
    can %i[read update], Beneficiaire, evaluations: { responsable_suivi_id: compte.id }
    can %i[read update], Beneficiaire, evaluations: { campagne: { compte_id: compte.id } }
    can %i[read update], Beneficiaire, evaluations: {
      campagne: { campagne_compte_autorisations: { compte_id: compte.id } }
    }
    droit_beneficiaire_admin if compte.au_moins_admin? && !compte.administratif?
    droit_beneficiaire_structure(compte) if compte.structure_id.present?
  end

  def droit_beneficiaire_admin
    can(:destroy, Beneficiaire) { |b| b.evaluations.empty? }
    can %i[fusionner renseigner_suivi_groupe], Beneficiaire
  end

  def droit_beneficiaire_structure(compte)
    if compte.validation_acceptee?
      can %i[read update], Beneficiaire, evaluations: {
        campagne: campagnes_publique_de_la_structure(compte)
      }
      can %i[fusionner renseigner_suivi_groupe], Beneficiaire
    end

    if compte.admin?
      can %i[read update], Beneficiaire, evaluations: {
        campagne: campagnes_de_la_structure(compte)
      }
    end
  end

  def droit_evenement(compte)
    cannot %i[update create destroy], Evenement
  end

  def droit_restitution(compte)
    can :manage, Restitution::Base, campagne: { compte_id: compte.id }
    can :manage, Restitution::Base, campagne: campagnes_publique_de_la_structure(compte)
  end

  def droit_compte(compte)
    if compte.validation_acceptee?
      structure_ids = compte.admin? ? compte.structure.subtree_ids : compte.structure_id
      can :read, Compte, structure_id: structure_ids
    end
    can %i[read update], compte
    can :accepter_cgu, compte
    comptes_generiques_ou_comptes_admin(compte)
    droits_validation_comptes(compte)
    cannot(:destroy, Compte) { |c| Campagne.exists?(compte: c) }
    cannot :update, compte if compte.email == Eva::EMAIL_DEMO
  end

  def droit_structure(compte)
    droit_structure_lecture_et_update(compte)
    droit_structure_invitation(compte)
    cannot(:destroy, Structure) { |s| Compte.exists?(structure: s) }
    cannot %i[read update create destroy], StructureOpco if compte.administratif?
    return if compte.structure_id.present?

    can :read, ActiveAdmin::Page, name: "recherche_structure",
                                  namespace_name: "admin"
    can :create, StructureLocale
  end

  def droit_structure_lecture_et_update(compte)
    if compte.validation_acceptee?
      structure_ids = compte.admin? ? compte.structure.subtree_ids : compte.structure_id
      can :read, Structure, id: structure_ids
    end
    return unless compte.admin?

    structure_ids = compte.structure.subtree_ids
    can :update, Structure, id: structure_ids
  end

  def droit_structure_invitation(compte)
    return unless (compte.admin? || compte.conseiller?) && compte.structure_id.present?

    structure_ids = compte.admin? ? compte.structure.subtree_ids : [ compte.structure_id ]
    can :envoyer_invitation, StructureLocale, id: structure_ids
  end

  def droit_actualite(compte)
    can :read, Actualite
    can :manage, Actualite if compte.superadmin?
  end

  def droits_cmr
    can %i[read telecharger_attestation], :all
    cannot(%i[update create destroy], :all)
    can(%i[update], compte)
    cannot(:read, AnnonceGenerale)
    cannot(:read, SourceAide)
    cannot %i[fusionner renseigner_suivi_groupe], Beneficiaire
    cannot(%i[mise_en_action renseigner_qualification renseigner_date_revue] +
           DROITS_ACCOMPAGNEMENT, Evaluation)
    cannot(%i[autoriser_compte revoquer_compte], Campagne)
  end

  def campagnes_de_la_structure(compte)
    { compte: { structure_id: compte.structure.subtree_ids } }
  end

  def campagnes_publique_de_la_structure(compte)
    { compte: { structure_id: compte.structure_id }, privee: false }
  end

  def comptes_generiques_ou_comptes_admin(compte)
    return unless compte.admin? || compte.compte_generique?

    structure_ids = compte.structure.subtree_ids
    can :create, Compte unless compte.administratif?
    can :update, Compte, structure_id: structure_ids
    can :edit_role, Compte, structure_id: structure_ids
    cannot :edit_role, compte if compte.compte_generique?
    can :destroy, Compte, structure_id: structure_ids, role: %i[conseiller]
  end

  def droits_validation_comptes(compte)
    if compte.au_moins_admin?
      structure_ids = compte.structure.subtree_ids
      can %i[autoriser refuser verifier], Compte, structure_id: structure_ids
    end
    cannot :refuser, Compte, &:au_moins_admin?
  end

  def can_create_campagne?(compte)
    compte.structure&.autorisation_creation_campagne || compte.admin? || compte.superadmin?
  end
end

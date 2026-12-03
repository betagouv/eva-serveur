module StructureHelper
  def actions_structure(type)
    [
      { label: t("admin.structures.liste.voir"), type: :read, url: :"admin_#{type}_path" },
      { label: t("admin.structures.liste.modifier"), type: :edit,
        url: :"edit_admin_#{type}_path" },
      { label: t("admin.structures.liste.supprimer"), type: :destroy,
        url: :"admin_#{type}_path", method: :delete,
        data: { confirm: t("admin.structures.liste.confirmation_suppression") } }
    ]
  end

  def opco_id_associe(structure)
    structure.opco_id
  end

  def adresse_ou_code_postal(structure)
    return structure.adresse if structure.adresse.present?
    return structure.code_postal if structure.code_postal.present?

    nil
  end

  def structure_necessite_saisie_code_postal?(structure)
    structure.is_a?(StructureLocale) &&
      (structure.code_postal_manquant? || structure.errors.include?(:code_postal))
  end

  def traduction_type_structure(type_structure)
    I18n.t(
      "activerecord.attributes.structure.type_structure.#{type_structure}"
    )
  end

  def collection_types_structures
    StructureLocale::TYPES_STRUCTURES.map do |type_structure|
      [ traduction_type_structure(type_structure), type_structure ]
    end
  end

  def traduction_usage(usage)
    I18n.t("activerecord.attributes.structure.usage.#{usage}")
  end

  # Teintes des logos Eva (bleu) et Evapro (gris par défaut des badges)
  def classe_badge_usage(usage)
    "fr-badge--blue-cumulus" if usage == AvecUsage::USAGE_EVA
  end

  def badge_usage(usage)
    render(BadgeComponent.new(contenu: traduction_usage(usage),
                              class_couleur: classe_badge_usage(usage)))
  end

  def collection_usages
    AvecUsage::USAGE.map do |usage|
      [ traduction_usage(usage), usage ]
    end
  end

  def collection_opcos
    Opco.order(:nom).map { |opco| [ opco.nom, opco.id ] }
  end

  def cree_structure_demo
    StructureLocale.transaction do
      StructureLocale.where(nom: Eva::STRUCTURE_DEMO).first_or_create do |s|
        s.type_structure = :autre
        s.code_postal = "69003"
        s.siret = "12345678901234"
      end
    end
  end

  def vide_compte(compte)
    Campagne.with_deleted.where(compte: compte).find_each do |campagne|
      logger.info "destruction de la campagne #{campagne.libelle}"
      Evaluation.with_deleted.where(campagne: campagne).find_each do |evaluation|
        detruit_evaluation_et_beneficiaire_orphelin(evaluation)
      end
      campagne.really_destroy!
    end
  end

  def badge_class(autorisation_creation_campagne)
    autorisation_creation_campagne ? "fr-badge--green-emeraude" : "fr-badge--orange-terre-battue"
  end

  def traduction_autorisation_creation_campagne(autorisation_creation_campagne)
    I18n.t("activerecord.attributes.structure.autorisation_creation_campagne_#{autorisation_creation_campagne}") # rubocop:disable Layout/LineLength
  end

  def siret_requis?(structure, ability)
    return false if ability.can?(:manage, Compte)

    structure.new_record? || structure.siret.present?
  end

  def format_statut_siret(statut_siret)
    return I18n.t("activerecord.attributes.structure.statut_siret_false") if statut_siret.nil?

    I18n.t("activerecord.attributes.structure.statut_siret_#{statut_siret}")
  end

  private

  def detruit_evaluation_et_beneficiaire_orphelin(evaluation)
    beneficiaire_id = evaluation.beneficiaire_id
    evaluation.really_destroy!
    return if Evaluation.with_deleted.exists?(beneficiaire_id: beneficiaire_id)

    Beneficiaire.with_deleted.find_by(id: beneficiaire_id)&.really_destroy!
  end
end

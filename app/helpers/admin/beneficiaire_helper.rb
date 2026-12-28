module Admin
  module BeneficiaireHelper
    def statut_suivi_beneficiaire(beneficiaire, beneficiaires)
      render StatutSuiviComponent.new(statut: statuts_suivi(beneficiaires)[beneficiaire.id])
    end

    def pastille_beneficiaire(beneficiaire, beneficiaires)
      statut = statuts_suivi(beneficiaires)[beneficiaire.id]
      return unless Beneficiaires::StatutSuivi.en_difficulte?(statut)

      render PastilleComponent.new(
        couleur: "alerte",
        tooltip_content: t("components.pastille.difficultes_competences_de_base")
      )
    end

    def actions_beneficiaire
      [
        { label: t("admin.beneficiaires.index.voir"), type: :read, url: :admin_beneficiaire_path },
        { label: t("admin.beneficiaires.index.modifier"), type: :edit,
          url: :edit_admin_beneficiaire_path },
        { label: t("admin.beneficiaires.index.supprimer"), type: :destroy,
          url: :admin_beneficiaire_path, method: :delete,
          data: { confirm: t("admin.beneficiaires.index.confirmation_suppression") } }
      ]
    end

    private

    def statuts_suivi(beneficiaires)
      @statuts_suivi_beneficiaires ||= Beneficiaires::StatutSuivi.par_beneficiaire(beneficiaires.map(&:id))
    end
  end
end

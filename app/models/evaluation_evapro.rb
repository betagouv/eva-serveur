class EvaluationEvapro < Evaluation
  SITUATION_COMPETENCES_EVAPRO = [
    Situation::DIAG_RISQUES_ENTREPRISE,
    Situation::EVALUATION_IMPACT_GENERAL
  ].freeze

  SCORE_TO_LETTRE = {
    "faible" => "A",
    "moyen" => "B",
    "fort" => "C",
    "tres_fort" => "D"
  }.freeze

  NIVEAUX_COMPLETUDE = %w[incomplete complete].freeze

  enum :completude, NIVEAUX_COMPLETUDE.zip(NIVEAUX_COMPLETUDE).to_h

  scope :beneficiaire_nom_contient, lambda { |terme|
    where(beneficiaire_id: Beneficiaire.nom_contient(terme).select(:id))
  }

  def self.ransackable_scopes(_auth_object = nil)
    %i[beneficiaire_nom_contient]
  end

  def self.ransackable_scopes_skip_sanitize_args
    %i[beneficiaire_nom_contient]
  end

  def classe_restitution
    Restitution::GlobaleEvapro
  end

  def opco_financeur
    structure&.opco_financeur
  end

  def opco
    structure&.opco
  end

  def restitution_pro(restitution_globale)
    EvaluationsEvapro::Restitution.new(restitution_globale: restitution_globale)
  end

  def titre
    structure&.nom
  end
end

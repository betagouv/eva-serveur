class DetailsEvaluationComponent < ViewComponent::Base
  def initialize(evaluation:)
    @evaluation = evaluation
    @beneficiaire = evaluation.beneficiaire
    @campagne = evaluation.campagne
  end
end

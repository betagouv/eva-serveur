require "rails_helper"

describe Structures::StatutsActivite do
  def cree_structure_avec_evaluations(dates)
    structure = create :structure_locale
    compte = create :compte_admin, structure: structure
    campagne = create :campagne, compte: compte
    dates.each { |date| create :evaluation, campagne: campagne, created_at: date }
    structure
  end

  before do
    create :structure_locale
    cree_structure_avec_evaluations([])
    cree_structure_avec_evaluations([ 1.day.ago ])
    cree_structure_avec_evaluations([ 1.day.ago ] * 3)
    cree_structure_avec_evaluations([ 1.month.ago ] * 4)
    cree_structure_avec_evaluations([ 4.months.ago ] * 5)
    cree_structure_avec_evaluations([ 1.year.ago ] * 4)
    cree_structure_avec_evaluations([ 1.year.ago ] * 3 + [ 1.week.ago ])
    supprimees = cree_structure_avec_evaluations([ 1.day.ago ] * 4)
    Evaluation.joins(campagne: :compte).where(comptes: { structure_id: supprimees.id })
              .find_each(&:destroy)
    campagne_supprimee = cree_structure_avec_evaluations([ 1.day.ago ])
    Campagne.joins(:compte).where(comptes: { structure_id: campagne_supprimee.id })
            .find_each(&:destroy)
    cree_structure_avec_evaluations([ 1.day.ago ] * 4).destroy
  end

  %i[sans_campagne pas_vraiment_utilisatrices non_activees actives inactives
     abandonnistes].each do |statut|
    it "retrouve les mêmes structures que le scope Structure.#{statut}" do
      expect(described_class.new.ids(statut)).to match_array(Structure.public_send(statut).ids)
    end
  end

  it "ne calcule qu'une fois le nombre et la date des évaluations par structure" do
    statuts_activite = described_class.new
    requetes = []
    abonnement = ActiveSupport::Notifications.subscribe("sql.active_record") do |*, donnees|
      requetes << donnees[:sql] if donnees[:sql].include?("COUNT(evaluations.id)")
    end

    %i[non_activees actives inactives abandonnistes].each { statuts_activite.ids(it) }

    expect(requetes.size).to eq 1
  ensure
    ActiveSupport::Notifications.unsubscribe(abonnement)
  end
end

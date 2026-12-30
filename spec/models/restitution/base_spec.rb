require 'rails_helper'

describe Restitution::Base do
  let(:evenements)  { [] }
  let(:campagne)    { build(:campagne) }
  let(:restitution) { described_class.new(campagne, evenements) }
  let(:evaluation)  { create :evaluation }
  let(:situation)   { create :situation_controle }
  let!(:partie) { create :partie, evaluation: evaluation, situation: situation }

  describe "#display_name" do
    let(:evenements) { [ create(:evenement_demarrage, partie: partie) ] }

    it "identifie la restitution par sa situation et sa date" do
      partie.update!(created_at: Time.zone.local(2026, 3, 12, 14, 5))

      date = I18n.l(partie.created_at, format: :avec_heure)
      expect(restitution.display_name).to eq "#{situation.libelle} - #{date}"
    end
  end

  describe "#abandon?" do
    context "lorsque l'événement est en dernier" do
      let!(:evenements) do
        [
          create(:evenement_piece_bien_placee, partie: partie),
          create(:evenement_piece_mal_placee, partie: partie),
          create(:evenement_abandon, partie: partie)
        ]
      end

      it { expect(restitution.abandon?).to be(true) }
    end

    context "lorsque l'événement n'est pas en dernier" do
      let!(:evenements) do
        [
          create(:evenement_abandon, partie: partie),
          create(:evenement_piece_apparition, partie: partie)
        ]
      end

      it { expect(restitution.abandon?).to be(true) }
    end
  end

  context 'renvoie le nombre de réécoute de la consigne' do
    let(:evenements) do
      [
        build(:evenement_demarrage),
        build(:evenement_rejoue_consigne),
        build(:evenement_rejoue_consigne)
      ]
    end

    it { expect(restitution.nombre_rejoue_consigne).to be(2) }
  end

  context "avec une liste d'au moins un événement" do
    let(:evenements) { [ build(:evenement_demarrage, partie: partie) ] }

    it "renvoie l'évaluation associée" do
      expect(restitution.evaluation).to eql(evaluation)
    end

    it 'renvoie le session_id' do
      expect(restitution.session_id).to eql(partie.session_id)
    end

    it 'renvoie la partie' do
      expect(restitution.partie).to eql(partie)
    end
  end

  context 'renvoie par défaut une liste vide pour les compétences évaluées' do
    it { expect(restitution.competences).to eql({}) }
  end

  describe '#termine?' do
    context "retourne true lorsque l'événement de fin est trouvé" do
      let(:evenements) do
        [
          build(:evenement_demarrage),
          build(:evenement_fin_situation)
        ]
      end

      it { expect(restitution.termine?).to be true }
    end

    context "retourne false lorsque l'événement de fin n'est pas trouvé" do
      let(:evenements) { [ build(:evenement_demarrage) ] }

      it { expect(described_class.new(campagne, evenements).termine?).to be false }
    end
  end

  describe '#efficience' do
    it "retourne l'efficience sans les compétences persévérance et compréhension consigne" do
      expect(restitution).to receive(:competences).and_return(
        Competence::PERSEVERANCE => Competence::NIVEAU_1,
        Competence::COMPREHENSION_CONSIGNE => Competence::NIVEAU_1,
        Competence::RAPIDITE => Competence::NIVEAU_3,
        Competence::COMPARAISON_TRI => Competence::NIVEAU_4,
        Competence::ATTENTION_CONCENTRATION => Competence::NIVEAU_4
      )
      expect(restitution.efficience).to be(91)
    end

    it 'retourne une efficience indéterminé si une compétences indéterminé' do
      expect(restitution).to receive(:competences).and_return(
        Competence::RAPIDITE => Competence::NIVEAU_1,
        Competence::COMPARAISON_TRI => Competence::NIVEAU_INDETERMINE,
        Competence::ATTENTION_CONCENTRATION => Competence::NIVEAU_2
      )
      expect(restitution.efficience).to eql(Competence::NIVEAU_INDETERMINE)
    end

    it "retourne 0 lorsque rien n'a été mesuré" do
      expect(restitution).to receive(:competences).and_return({})
      expect(restitution.efficience).to be(0)
    end
  end

  describe '#score' do
    it 'renvoie nil par défaut' do
      expect(restitution.score).to be_nil
    end
  end

  describe '#persiste' do
    let(:evenements) do
      [
        build(:evenement_demarrage, session_id: partie.session_id)
      ]
    end

    before do
      allow(restitution).to receive_messages(
        calcule_metriques: { metric1: 10, metric2: 20 },
        competences_de_base: { competence1: 30 },
        competences: { competence2: 40 },
        synthese: { synthese_key: 'synthese_value' }
      )

      restitution.instance_variable_set(:@partie, partie)
    end

    it 'updates the partie with calculated metrics, competencies, and synthesis' do
      restitution.persiste

      partie.reload
      expect(partie.synthese).to eq({ "synthese_key" => 'synthese_value' })
      expect(partie.competences).to eq({ "competence2" => 40 })
      expect(partie.competences_de_base).to eq({ "competence1" => 30 })
      expect(partie.metriques).to eq({ "metric1" => 10, "metric2" => 20 })
    end
  end
end

require "rails_helper"

describe Questionnaires::FiltresActifs do
  def libelles(q)
    described_class.new(q, questions: Question.all).filtres.map(&:libelle)
  end

  it "n'a aucun filtre sans paramètre de recherche" do
    expect(libelles(nil)).to be_empty
  end

  it "décrit la recherche" do
    expect(libelles({ "libelle_contains_unaccent" => "numératie" }))
      .to eq [ I18n.t("admin.questionnaires.filtres.tags.recherche", valeur: "numératie") ]
  end

  it "décrit la question par son libellé" do
    question = create :question_saisie, libelle: "Ma question"

    expect(libelles({ "questions_id_eq" => question.id.to_s }))
      .to eq [ I18n.t("admin.questionnaires.filtres.tags.question", valeur: question.display_name) ]
  end
end

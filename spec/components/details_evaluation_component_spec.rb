require "rails_helper"

describe DetailsEvaluationComponent, type: :component do
  let(:evaluation) do
    create(:evaluation, :eva, debutee_le: Time.zone.local(2023, 5, 6, 18, 4))
  end

  before { render_inline(described_class.new(evaluation: evaluation)) }

  it "s'ancre pour le lien du menu latéral" do
    expect(page).to have_css("#evaluation__details.evaluation-sidebar__bloc")
  end

  it "n'affiche ni le nom ni de titre" do
    expect(page).to have_no_css("h1, h2")
  end

  it "mène du code bénéficiaire à la fiche bénéficiaire" do
    expect(page).to have_link(evaluation.beneficiaire.code_beneficiaire,
                              href: "/admin/beneficiaires/#{evaluation.beneficiaire.id}",
                              class: %w[fr-link fr-link--sm])
  end

  it "mène de la campagne à sa page" do
    expect(page).to have_link(evaluation.campagne.libelle,
                              href: "/admin/campagnes/#{evaluation.campagne.id}",
                              class: %w[fr-link fr-link--sm])
  end

  it "affiche la date de début avec l'heure" do
    expect(page).to have_css(".details-evaluation__valeur",
                             text: I18n.l(evaluation.debutee_le, format: :avec_heure))
  end
end

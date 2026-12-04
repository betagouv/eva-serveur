require "rails_helper"

describe NomAnonymisableComponent, type: :component do
  before { render_inline(described_class.new(beneficiaire)) }

  context "quand le bénéficiaire est anonymisé" do
    let(:beneficiaire) { build(:beneficiaire, nom: Beneficiaire::NOM_ANONYME, anonymise_le: Time.current) }

    it "affiche l'œil barré devant le nom" do
      expect(page).to have_css(".nom-anonymisable .fr-icon-eye-off-line[aria-hidden='true']")
    end

    it "affiche Utilisateur anonyme" do
      expect(page).to have_css(".nom-anonymisable", text: Beneficiaire::NOM_ANONYME)
    end
  end

  context "quand le bénéficiaire n'est pas anonymisé" do
    let(:beneficiaire) { build(:beneficiaire, nom: "Jean Dupont") }

    it "affiche son nom sans icône" do
      expect(page).to have_css(".nom-anonymisable", text: "Jean Dupont")
      expect(page).to have_no_css(".nom-anonymisable .fr-icon-eye-off-line")
    end
  end
end

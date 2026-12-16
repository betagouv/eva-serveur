require "rails_helper"

describe TypographieHelper, type: :helper do
  describe "#insecables_autour_des_guillemets" do
    let(:resultat) { helper.insecables_autour_des_guillemets(libelle) }

    context "quand les guillemets sont séparés du mot par des espaces ordinaires" do
      let(:libelle) { "Parcours « complet » et « court »" }

      it "aucun guillemet ne peut passer seul à la ligne" do
        expect(resultat).to eq "Parcours « complet » et « court »"
      end
    end

    context "quand les guillemets sont collés au mot sans espace" do
      let(:libelle) { "Parcours «complet»" }

      it "les guillemets prennent l'espace insécable de la typographie française" do
        expect(resultat).to eq "Parcours « complet »"
      end
    end

    context "quand le libellé n'a pas de guillemets" do
      let(:libelle) { "Parcours complet" }

      it "le libellé reste tel quel" do
        expect(resultat).to eq "Parcours complet"
      end
    end
  end
end

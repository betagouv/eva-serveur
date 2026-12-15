require 'rails_helper'

describe ParcoursType, type: :model do
  it { is_expected.to validate_presence_of :libelle }
  it { is_expected.to validate_presence_of :duree_moyenne }
  it { is_expected.to validate_presence_of :nom_technique }
  it { is_expected.to validate_uniqueness_of :nom_technique }
  it { is_expected.to have_many(:opco_parcours_types).dependent(:destroy) }

  describe ".libelle_nom_technique_ou_description_contient" do
    let!(:par_libelle) { create(:parcours_type, libelle: "Évaluation sécurité") }
    let!(:par_nom_technique) { create(:parcours_type, nom_technique: "eva_securite") }
    let!(:par_description) { create(:parcours_type, description: "Parcours sur la Sécurité") }
    let!(:autre) { create(:parcours_type, libelle: "Livraison", description: "Inventaire") }

    it "trouve les parcours type par libellé, nom technique ou description, " \
       "sans tenir compte des accents ni de la casse" do
      expect(described_class.libelle_nom_technique_ou_description_contient("SECURITE"))
        .to contain_exactly(par_libelle, par_nom_technique, par_description)
    end
  end

  it 'retourne false lorsque la configuration du parcours type ne contient pas la livraison' do
    parcours_type_sans_livraison = create :parcours_type
    expect(parcours_type_sans_livraison.option_redaction?).to be(false)
  end

  it 'retourne true lorsque la configuration du parcours type contient la livraison' do
    parcours_type_avec_livraison = create :parcours_type, :competences_de_base
    expect(parcours_type_avec_livraison.option_redaction?).to be(true)
  end

  it do
    expect(subject)
      .to have_many(:situations_configurations).order(position: :asc).dependent(:destroy)
  end
end

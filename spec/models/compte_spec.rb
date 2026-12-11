require "rails_helper"

describe Compte do
  it do
    expect(subject).to define_enum_for(:role)
      .with_values(
        superadmin: "superadmin",
        charge_mission_regionale: "charge_mission_regionale",
        admin: "admin",
        conseiller: "conseiller",
        compte_generique: "compte_generique"
      )
      .backed_by_column_of_type(:string)
  end

  it { is_expected.to belong_to(:structure).optional }
  it { is_expected.to validate_presence_of :statut_validation }
  it { is_expected.to validate_presence_of :nom }
  it { is_expected.to validate_presence_of :prenom }

  describe "validation du SIRET" do
    context "quand le SIRET est valide" do
      it "accepte la validation" do
        compte = build(:compte, siret: "12345678901234")
        expect(compte.valid?).to be(true)
      end
    end

    context "quand le SIRET est invalide" do
      it "refuse la validation" do
        compte = build(:compte, siret: "123456789012345")
        expect(compte.valid?).to be(false)
        message = I18n.t("errors.attributes.siret.invalid")
        expect(compte.errors[:siret]).to include(message)
      end
    end
  end

  describe "validation des informations personnelles" do
    let(:compte) { build(:compte, nom: nil, prenom: nil) }

    before do
      allow(compte).to receive(:email_changed?).and_return(true)
      allow(Truemail).to receive(:valid?).and_return(true)
    end

    context "quand le formulaire est soumis sans nom ni prénom" do
      it "refuse la validation car cette étape ne contrôlait pas la présence" do
        compte.valid?(:informations_compte)

        expect(compte.errors[:nom]).to include(I18n.t("errors.messages.blank"))
        expect(compte.errors[:prenom]).to include(I18n.t("errors.messages.blank"))
      end
    end
  end

  context "quand un compte a été soft-delete" do
    let(:compte) do
      build :compte, email: "mon-email-supprime@example.com"
    end

    before do
      autre_compte = create :compte, email: "mon-email-supprime@example.com"
      autre_compte.destroy
    end

    it "Peut ré-utiliser l'adresse email d'un compte effacé" do
      expect(compte.save).to be true
    end
  end

  it do
    expect(subject).to define_enum_for(:statut_validation)
      .with_values(%i[en_attente acceptee refusee])
      .with_prefix(:validation)
  end

  it { expect(described_class.new(prenom: "Pepa", nom: "Pig").display_name).to eql("Pepa Pig") }
  it { expect(described_class.new.display_name).to eql("") }

  describe "#cree_via_invitation_acceptee?" do
    it "retourne false sans compte persisté" do
      expect(build(:compte)).not_to be_cree_via_invitation_acceptee
    end

    it "retourne false sans invitation acceptée liée" do
      expect(create(:compte)).not_to be_cree_via_invitation_acceptee
    end

    it "retourne vrai lorsqu'une invitation acceptée référence le compte" do
      compte = create(:compte)
      create(:invitation, :acceptee, compte: compte, structure: create(:structure_locale),
             invitant: create(:compte_admin))
      expect(compte.reload).to be_cree_via_invitation_acceptee
    end
  end

  describe "#rattache_a_structure_invitation?" do
    let(:structure_invitation) { create(:structure_locale) }
    let(:compte) do
      create(:compte, structure: nil, etape_inscription: "assignation_structure")
    end

    before do
      create(:invitation, :acceptee, compte: compte, structure: structure_invitation,
             invitant: create(:compte_admin))
    end

    it "retourne vrai lorsque le compte est rattaché à la structure de son invitation" do
      compte.update!(structure: structure_invitation)
      expect(compte).to be_rattache_a_structure_invitation
    end

    it "retourne false lorsque le compte est rattaché à une autre structure" do
      compte.update!(structure: create(:structure_locale))
      expect(compte).not_to be_rattache_a_structure_invitation
    end

    it "retourne false lorsque le compte n'est rattaché à aucune structure" do
      expect(compte).not_to be_rattache_a_structure_invitation
    end

    it "ignore une structure assignée sans être enregistrée" do
      compte.structure = structure_invitation
      expect(compte).not_to be_rattache_a_structure_invitation
    end

    it "retourne false sans invitation acceptée" do
      Invitation.update_all(statut: "annulee")
      compte.update!(structure: structure_invitation)
      expect(compte).not_to be_rattache_a_structure_invitation
    end
  end

  it do
    expect(described_class.new(email: "pepa@france5.fr").display_name)
      .to eql("pepa@france5.fr")
  end

  it do
    expect(described_class.new(nom: "Pig", email: "pepa@france5.fr").display_name)
      .to eql("Pig")
  end

  it do
    expect(described_class.new(prenom: "Pepa", nom: "Pig", email: "pepa@france5.fr").display_name)
      .to eql("Pepa Pig")
  end

  describe "validation DNS de l'email" do
    let(:compte) { described_class.new email: "email@example.com" }

    before do
      allow(compte).to receive(:email_changed?).and_return(true)
      allow(Truemail).to receive(:valid?).and_return(true)
    end

    context "quand l'email est valide" do
      before { compte.valid? }

      it { expect(compte.errors[:email]).to be_blank }
    end

    context "quand l'email est invalide" do
      before do
        allow(Truemail).to receive(:valid?).with("email@example.com").and_return(false)
        compte.valid?
      end

      it { expect(compte.errors[:email]).to include(I18n.t("errors.messages.invalid")) }
    end

    context "quand l'email du compte n'est pas modifié" do
      before do
        allow(compte).to receive(:email_changed?).and_return(false)
        compte.valid?
      end

      it { expect(Truemail).not_to have_received(:valid?).with("email@example.com") }
    end
  end

  describe "#au_moins_admin?" do
    it { expect(described_class.new(role: "superadmin").au_moins_admin?).to be(true) }
    it { expect(described_class.new(role: "admin").au_moins_admin?).to be(true) }
    it { expect(described_class.new(role: "compte_generique").au_moins_admin?).to be(true) }
    it { expect(described_class.new(role: "conseiller").au_moins_admin?).to be(false) }
  end

  describe "#administratif?" do
    context "quand le compte appartient à une structure administrative" do
      let(:structure_administrative) { StructureAdministrative.new }
      let(:compte) { described_class.new(role: "admin", structure: structure_administrative) }

      it { expect(compte.administratif?).to be(true) }
    end

    context "quand le compte appartient à une structure locale" do
      let(:structure_locale) { StructureLocale.new }
      let(:compte) { described_class.new(role: "admin", structure: structure_locale) }

      it { expect(compte.administratif?).to be(false) }
    end

    context "quand le compte n'a pas de structure" do
      let(:compte) { described_class.new(role: "admin", structure: nil) }

      it { expect(compte.administratif?).to be(false) }
    end
  end

  describe "#utilisateur_opco?" do
    let(:compte) { build(:compte, structure: structure) }

    context "quand le type de la structure est une structure Opco" do
      let(:structure) { build(:structure_opco) }

      it "retourne true" do
        expect(compte.utilisateur_opco?).to be(true)
      end
    end

    context "quand la structure n'est pas de type Opco" do
      let(:structure) { build(:structure_administrative) }


      it "retourne false" do
        expect(compte.utilisateur_opco?).to be(false)
      end
    end

    context "quand le compte n'a pas de structure" do
      let(:structure) { nil }

      it "retourne false" do
        expect(compte.utilisateur_opco?).to be(false)
      end
    end
  end

  describe "#utilisateur_evapro?" do
    subject(:utilisateur_evapro?) { compte.utilisateur_evapro? }

    context "quand la structure est une entreprise Eva" do
      let(:structure) do
        build(:structure_locale,
              type_structure: "entreprise",
              usage: AvecUsage::USAGE_EVAPRO)
      end
      let(:compte) { build(:compte, structure: structure) }

      it { expect(utilisateur_evapro?).to be(true) }
    end

    context "quand la structure n'est pas une entreprise Eva" do
      let(:structure) do
        build(:structure_locale,
              type_structure: "mission_locale",
              usage: AvecUsage::USAGE_EVA)
      end
      let(:compte) { build(:compte, structure: structure) }

      it { expect(utilisateur_evapro?).to be(false) }
    end

    context "quand la structure administrative est Evapro" do
      let(:structure) do
        build(:structure_administrative, usage: AvecUsage::USAGE_EVAPRO)
      end
      let(:compte) { build(:compte, structure: structure) }

      it { expect(utilisateur_evapro?).to be(true) }
    end

    context "quand le compte n'a pas de structure" do
      let(:compte) { build(:compte, structure: nil) }

      it { expect(utilisateur_evapro?).to be(false) }
    end
  end

  describe "#en_attente_restreint?" do
    let(:structure) { create(:structure_locale, :avec_admin) }

    it "est vrai lorsque le compte correspond au profil restreint (aligné Ability)" do
      compte = create(
        :compte_conseiller,
        :en_attente,
        structure: structure,
        etape_inscription: "nouveau",
        exempte_restriction_acces_attente: false
      )

      expect(compte.en_attente_restreint?).to be(true)
    end

    it "est faux lorsque la restriction accès attente est levée" do
      compte = create(
        :compte_conseiller,
        :en_attente,
        :exempte_restriction_acces_attente,
        structure: structure
      )

      expect(compte.en_attente_restreint?).to be(false)
    end

    it "est faux lorsque le compte est accepté" do
      compte = create(:compte_conseiller, :acceptee, structure: structure)

      expect(compte.en_attente_restreint?).to be(false)
    end

    it "est vrai lorsque l'inscription est terminée mais la validation structure " \
       "est encore en attente" do
      compte = create(
        :compte_conseiller,
        :en_attente,
        structure: structure,
        etape_inscription: "complet",
        exempte_restriction_acces_attente: false
      )

      expect(compte.en_attente_restreint?).to be(true)
    end

    it "est faux lorsque le compte n'a pas encore de structure (parcours inscription)" do
      compte = create(
        :compte_conseiller,
        :en_attente,
        structure: nil,
        etape_inscription: "recherche_structure"
      )

      expect(compte.en_attente_restreint?).to be(false)
    end
  end

  describe "#rejoindre_structure" do
    let(:structure) { Structure.new }
    let(:compte) { described_class.new statut_validation: nil, role: nil }

    before do
      allow(compte).to receive(:autres_admins?).and_return(true)
      compte.rejoindre_structure(structure)
    end

    it { expect(compte.structure).to eql(structure) }
    it { expect(compte.statut_validation).to eql("en_attente") }
    it { expect(compte.role).to eql("conseiller") }
  end

  describe "verifie le statut s'il n'y a pas de structure" do
    context "Quand il y a une de structure" do
      let(:structure) { Structure.new }
      let(:compte) { described_class.new role: "admin", structure: structure }

      context "quand le statut est accepté" do
        before do
          compte.statut_validation = :acceptee
        end

        it "il n'y a pas d'erreur" do
          compte.valid?
          expect(compte.errors[:statut_validation]).to be_blank
        end
      end
    end

    context "Quand il n'y a pas de structure" do
      let(:compte) { described_class.new role: "conseiller", structure: nil }

      context "quand le statut est accepté" do
        before do
          compte.statut_validation = :acceptee
        end

        it "il signal une erreur" do
          compte.valid?
          expect(compte.errors[:statut_validation])
            .to include "doit être 'en attente' s'il n'y a pas de structure"
        end

        it "ne signal pas d'erreur si le compte est supprimé" do
          compte.deleted_at = Time.current
          compte.valid?
          expect(compte.errors[:statut_validation]).to be_blank
        end
      end

      context "quand le role n'est pas conseiller" do
        before do
          compte.role = :admin
        end

        it "il signal une erreur" do
          compte.valid?
          expect(compte.errors[:role])
            .to include "doit être 'conseiller' s'il n'y a pas de structure"
        end

        it "ne signal pas d'erreur si le compte est supprimé" do
          compte.deleted_at = Time.current
          compte.valid?
          expect(compte.errors[:statut_validation]).to be_blank
        end
      end

      context "quand le statut est en_attente et le role conseiller" do
        before do
          compte.statut_validation = :en_attente
        end

        it "il n'y a pas d'erreur" do
          compte.valid?
          expect(compte.errors[:statut_validation]).to be_blank
        end
      end
    end
  end

  describe "verifie la présence d'un admin" do
    let(:structure) { Structure.new(nom: "Ma Structure") }
    let(:compte) { described_class.new structure: structure }

    context "quand il y a un autre admins dans la structure" do
      before do
        allow(compte).to receive(:autres_admins?).and_return(true)
      end

      it "peut ajouter un conseiller" do
        compte.role = "conseiller"
        compte.valid?
        expect(compte.errors[:role]).to be_blank
      end
    end

    context "quand il n'y a pas d'admin dans la structure" do
      before do
        allow(compte).to receive(:autres_admins?).and_return(false)
      end

      it "ajoute un admin" do
        compte.role = "admin"
        compte.valid?
        expect(compte.errors[:role]).to be_blank
      end

      it "refuse d'ajouter un simple conseiller" do
        compte.role = "conseiller"
        compte.valid?
        expect(compte.errors[:role])
          .to include "La structure « Ma Structure » doit avoir au moins un administrateur"
      end

      it "peut supprimer un conseiller" do
        compte.role = "conseiller"
        compte.deleted_at = Time.current
        compte.valid?
        expect(compte.errors[:role]).to be_blank
      end

      it "ne peut pas ajouter un compte refusé" do
        compte.role = "admin"
        compte.statut_validation = "refusee"
        compte.valid?
        expect(compte.errors[:role]).to be_blank
        expect(compte.errors[:statut_validation])
          .to include "La structure doit avoir au moins un administrateur autorisé"
      end
    end

    context "quand un conseiller existe déjà dans une structure sans admin" do
      let(:structure) { create :structure, nom: "Ma Structure" }
      let(:compte) do
        compte = create :compte_admin, structure: structure
        compte.update_column(:role, "conseiller")
        compte.reload
      end

      it "peut modifier ses informations" do
        compte.nom = "Nouveau nom"
        expect(compte).to be_valid
      end
    end

    context "quand un conseiller existant rejoint une structure sans admin" do
      let(:structure) { create :structure, nom: "Ma Structure" }
      let(:compte) { create :compte_conseiller, structure: create(:structure, :avec_admin) }

      it "refuse le changement de structure" do
        compte.structure = structure
        compte.valid?
        expect(compte.errors[:role])
          .to include "La structure « Ma Structure » doit avoir au moins un administrateur"
      end
    end

    context "quand le seul admin existant de la structure devient conseiller" do
      let(:structure) { create :structure, nom: "Ma Structure" }
      let(:compte) { create :compte_admin, structure: structure }

      it "refuse le changement de rôle" do
        compte.role = "conseiller"
        compte.valid?
        expect(compte.errors[:role])
          .to include "La structure « Ma Structure » doit avoir au moins un administrateur"
      end
    end

    context "quand le seul admin existant de la structure est refusé" do
      let(:structure) { create :structure }
      let(:compte) { create :compte_admin, structure: structure }

      it "refuse le changement de statut" do
        compte.statut_validation = "refusee"
        compte.valid?
        expect(compte.errors[:statut_validation])
          .to include "La structure doit avoir au moins un administrateur autorisé"
      end
    end

    context "Quand le compte n'a pas de structure" do
      it "le compte peut avoir un rôle de conseiller" do
        compte.role = "conseiller"
        compte.structure = nil
        compte.valid?
        expect(compte.errors[:role]).to be_blank
      end
    end

    context "quand le compte change de structure" do
      let(:structure) { create :structure, nom: "structure de départ" }
      let(:compte) { create :compte, role: :admin, structure: structure }
      let(:nouvelle_structure) { create :structure, :avec_admin }

      it "affiche une erreur sur le champ structure" do
        compte.structure = nouvelle_structure
        compte.valid?

        expect(compte.errors[:structure][0])
          .to include "Impossible de quiter la structure « structure de départ »"
      end
    end

    context "déplacement du dernier admin d'une structure" do
      let(:structure) { create :structure, nom: "structure de départ" }
      let(:compte) { create :compte, role: :admin, structure: structure }
      let(:nouvelle_structure) { create :structure, :avec_admin }

      it "on peut forcer le déplacement si necessaire" do
        compte.structure = nouvelle_structure
        compte.force_deplacement_structure = true

        expect(compte).to be_valid
      end
    end
  end

  describe "#assigne_role_admin_si_pas_d_admin" do
    let(:structure) { Structure.new }
    let(:compte) { described_class.new role: "conseiller" }

    context "quand il y a un autre admins dans la structure" do
      before do
        allow(compte).to receive(:autres_admins?).and_return(true)
      end

      it "n'assigne pas le role admin" do
        compte.assigne_role_admin_si_pas_d_admin
        expect(compte.role).to eq "conseiller"
        expect(compte.statut_validation).to eq "en_attente"
      end
    end

    context "quand il n'y a pas d'admin dans la structure" do
      before do
        allow(compte).to receive(:autres_admins?).and_return(false)
      end

      it "assigne le role admin" do
        compte.assigne_role_admin_si_pas_d_admin
        expect(compte.role).to eq "admin"
        expect(compte.statut_validation).to eq "acceptee"
      end
    end
  end

  describe ".de_la_structure" do
    let!(:structure1) { create :structure_locale }
    let!(:structure2) { create :structure_locale }
    let!(:compte1) { create :compte_admin, structure: structure1 }
    let!(:compte2) { create :compte_conseiller, structure: structure1 }
    let!(:compte3) { create :compte_admin, structure: structure2 }
    let!(:compte_sans_structure) do
      create :compte_conseiller, statut_validation: "en_attente", structure: nil
    end

    context "avec une structure valide" do
      it "retourne tous les comptes de cette structure" do
        comptes = described_class.de_la_structure(structure1)

        expect(comptes).to include(compte1, compte2)
        expect(comptes).not_to include(compte3)
      end
    end

    context "avec une structure nil" do
      it "retourne un ensemble vide" do
        comptes = described_class.de_la_structure(nil)

        expect(comptes).to be_empty
        expect(comptes.count).to eq(0)
      end
    end
  end

  describe "#destroy" do
    it "supprime les campagne_compte_autorisations associées" do
      admin = create :compte_admin
      compte = create :compte_conseiller, structure: admin.structure
      campagne = create :campagne, compte: admin
      autorisation = CampagneCompteAutorisation.create!(campagne_id: campagne.id,
                                                        compte_id: compte.id)

      compte.destroy
      expect(CampagneCompteAutorisation
        .only_deleted.find(autorisation.id).deleted_at).not_to be_nil
    end
  end

  describe ".nom_prenom_ou_email_contient" do
    let!(:compte) { create :compte, prenom: "Hélène", nom: "Dupré", email: "contact@exemple.fr" }
    let!(:autre) { create :compte, prenom: "Paul", nom: "Martin", email: "paul@ailleurs.fr" }

    it "trouve un compte par son prénom, sans tenir compte des accents ni de la casse" do
      expect(described_class.nom_prenom_ou_email_contient("HELENE")).to eq [ compte ]
    end

    it "trouve un compte par son nom" do
      expect(described_class.nom_prenom_ou_email_contient("dupre")).to eq [ compte ]
    end

    it "trouve un compte par son email" do
      expect(described_class.nom_prenom_ou_email_contient("exemple.fr")).to eq [ compte ]
    end

    it "trouve un compte par son prénom suivi de son nom" do
      expect(described_class.nom_prenom_ou_email_contient("helene dupre")).to eq [ compte ]
    end
  end
end

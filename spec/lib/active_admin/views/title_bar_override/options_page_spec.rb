require "rails_helper"

require "active_admin/views/title_bar_override/options_page"

RSpec.describe ActiveAdmin::Views::TitleBarOverride::OptionsPage do
  let(:presenters) { {} }
  let(:config) { double }
  let(:vue) { double }

  before do
    allow(config).to receive(:get_page_presenter) { |type_de_page| presenters[type_de_page] }
  end

  describe "#titre_dans_le_contenu?" do
    context "quand le détail déclare titre_dans_le_contenu: true" do
      let(:presenters) { { show: { titre_dans_le_contenu: true } } }

      it "retire le titre ActiveAdmin du détail" do
        options = described_class.new(config, "show")

        expect(options.titre_dans_le_contenu?(vue)).to be(true)
      end
    end

    context "quand le formulaire déclare titre_dans_le_contenu: true" do
      let(:presenters) { { form: { titre_dans_le_contenu: true } } }

      it "retire le titre ActiveAdmin à la création et à la modification, même après une erreur" do
        %w[new create edit update].each do |action|
          options = described_class.new(config, action)

          expect(options.titre_dans_le_contenu?(vue)).to be(true)
        end
      end
    end

    context "quand titre_dans_le_contenu est un proc" do
      let(:presenters) { { show: { titre_dans_le_contenu: proc { page_personnelle? } } } }

      it "ne retire le titre ActiveAdmin que si le proc est vrai pour la page affichée" do
        options = described_class.new(config, "show")

        expect(options.titre_dans_le_contenu?(double(page_personnelle?: true))).to be(true)
        expect(options.titre_dans_le_contenu?(double(page_personnelle?: false))).to be(false)
      end
    end

    context "quand la page ne déclare pas titre_dans_le_contenu" do
      let(:presenters) { { show: {} } }

      it "garde le titre ActiveAdmin" do
        options = described_class.new(config, "show")

        expect(options.titre_dans_le_contenu?(vue)).to be(false)
      end
    end
  end
end

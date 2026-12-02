class PanelComponent < ViewComponent::Base
  def initialize(titre:, classes: "", niveau_titre: 2)
    @titre = titre
    @classes = classes
    @niveau_titre = niveau_titre
  end

  def balise_titre
    "h#{@niveau_titre}"
  end
end

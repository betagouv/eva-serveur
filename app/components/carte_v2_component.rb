class CarteV2Component < ViewComponent::Base
  def initialize(titre: nil, sous_titre: nil, image: nil, classes: "", niveau_titre: 3)
    @titre = titre
    @sous_titre = sous_titre
    @image = image
    @classes = classes
    @balise_titre = "h#{niveau_titre}"
  end
end

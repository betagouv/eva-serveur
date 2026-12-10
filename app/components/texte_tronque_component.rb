class TexteTronqueComponent < ViewComponent::Base
  def initialize(texte:, lien: nil, lignes: 1)
    @texte = texte
    @lien = lien
    @lignes = lignes
    @id = "texte-tronque-#{SecureRandom.uuid}"
  end

  def classes
    [ "texte-tronque", ("texte-tronque--#{@lignes}-lignes" if @lignes > 1) ].compact.join(" ")
  end
end

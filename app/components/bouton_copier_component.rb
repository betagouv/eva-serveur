class BoutonCopierComponent < ViewComponent::Base
  def initialize(libelle:, texte:, classes: "", **options)
    @libelle = libelle
    @texte = texte
    @classes = classes
    @id_infobulle = "infobulle-copier-#{SecureRandom.uuid}"
    @options = options
    @aria = (options.delete(:aria) || {}).merge(describedby: @id_infobulle)
  end
end

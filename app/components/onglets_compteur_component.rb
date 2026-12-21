class OngletsCompteurComponent < ViewComponent::Base
  renders_many :onglets, lambda { |**options|
    OngletsCompteur::OngletComponent.new(id: "#{@id}-onglet-#{onglets.size + 1}",
                                         panneau: id_panneau, **options)
  }

  def initialize(id:, libelle:)
    @id = id
    @libelle = libelle
  end

  def id_panneau
    "#{@id}-panneau"
  end

  def id_onglet_courant
    onglets.find(&:courant).id
  end
end

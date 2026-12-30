# DsfrComponent::SearchComponent (dsfr-view-components) génère son propre <form> :
# il ne peut pas s'insérer dans le formulaire des filtres de liste, dont la recherche
# doit être soumise avec les filtres et le tri en cours.
#
# Ne pas utiliser le mot "code" dans champ ni dans libelle : l'extension Mots de passe
# iCloud prend alors la recherche pour un code de vérification et lui donne
# le focus, avant les liens d'évitement.
class BarreRechercheComponent < ViewComponent::Base
  def initialize(champ:, libelle:, libelle_bouton:, valeur: nil, variant: :md)
    @variant = variant
    @champ = champ
    @valeur = valeur
    @libelle = libelle
    @libelle_bouton = libelle_bouton
  end

  def classes
    class_names("fr-search-bar", "fr-search-bar--lg": @variant == :lg)
  end

  def id_champ
    @champ.to_s.delete("]").tr("^-a-zA-Z0-9:.", "_")
  end

  def id_messages
    "#{id_champ}-messages"
  end
end

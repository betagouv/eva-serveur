ActiveAdmin.register AnnonceGenerale do
  # La position dans le menu est gérée par NavigationComponent

  liste_dsfr
  bouton_nouveau_dans_titre "admin.annonce_generales.titre.nouvelle"

  config.sort_order = "created_at_desc"

  permit_params :texte, :afficher

  config.filters = false
end

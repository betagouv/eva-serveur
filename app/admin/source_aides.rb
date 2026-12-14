ActiveAdmin.register SourceAide do
  liste_dsfr
  bouton_nouveau_dans_titre "admin.source_aides.titre.nouvelle"

  permit_params :titre, :description, :url, :categorie, :type_document, :position

  config.filters = false
end

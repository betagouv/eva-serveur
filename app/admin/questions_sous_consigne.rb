ActiveAdmin.register QuestionSousConsigne do
  liste_dsfr

  includes :transcription_intitule

  permit_params :libelle, :nom_technique, :illustration, :supprimer_illustration,
                :supprimer_audio_intitule,
                transcriptions_attributes: %i[id categorie ecrit audio _destroy]

  bouton_nouveau_dans_titre "admin.question_sous_consignes.titre.nouvelle"
  config.remove_action_item(:telechargement_xls)
  config.filters = false

  contenu_dans_titre do
    render BoutonDsfrComponent.new(
      admin_import_xls_path(type: QuestionSousConsigne::QUESTION_TYPE, model: "question",
                            redirect_to: admin_question_sous_consignes_path),
      tag: :a, type: :secondary, size: :sm
    ).with_content(t("admin.question_sous_consignes.titre.importer"))
  end

  action_item :exporter_question, only: :show do
    bouton_export_question_xls(resource)
  end

  controller do
    include ExportQuestionsXls

    helper_method :filtres_actifs

    def filtres_actifs
      @filtres_actifs ||= QuestionsSousConsigne::FiltresActifs.new(params[:q]&.to_unsafe_h).filtres
    end
  end

  form partial: "form"

  index download_links: %i[xls]

  show do
    render partial: "show"
  end
end

ActiveAdmin.register QuestionClicDansTexte do
  liste_dsfr

  includes :transcription_intitule

  permit_params :categorie, :libelle, :nom_technique, :message,
                :suffix_reponse, :description, :passable, :reponse_placeholder,
                :illustration, :supprimer_illustration, :texte_sur_illustration,
                :supprimer_audio_intitule,
                :demarrage_audio_modalite_reponse,
                :supprimer_audio_modalite_reponse,
                :supprimer_audio_consigne,
                transcriptions_attributes: %i[id categorie ecrit audio _destroy]

  bouton_nouveau_dans_titre "admin.questions_clic_dans_texte.titre.nouvelle"
  config.remove_action_item(:telechargement_xls)
  config.filters = false

  contenu_dans_titre do
    render BoutonDsfrComponent.new(
      admin_import_xls_path(type: QuestionClicDansTexte::QUESTION_TYPE, model: "question",
                            redirect_to: admin_questions_clic_dans_texte_path),
      tag: :a, type: :secondary, size: :sm
    ).with_content(t("admin.questions_clic_dans_texte.titre.importer"))
  end

  action_item :exporter_question, only: :show do
    bouton_export_question_xls(resource)
  end

  controller do
    include ExportQuestionsXls

    helper_method :filtres_actifs

    def filtres_actifs
      @filtres_actifs ||= QuestionsClicDansTexte::FiltresActifs.new(params[:q]&.to_unsafe_h).filtres
    end
  end

  form partial: "form"

  index download_links: %i[xls]

  show do
    render partial: "show"
  end
end

ActiveAdmin.register QuestionClicDansImage do
  liste_dsfr

  includes :transcription_intitule

  before_action :set_question, only: %i[update]

  permit_params :libelle, :nom_technique, :description, :passable,
                :illustration, :supprimer_illustration,
                :supprimer_audio_intitule,
                :image_au_clic,
                :demarrage_audio_modalite_reponse,
                :zone_cliquable, :supprimer_zone_cliquable,
                :supprimer_audio_modalite_reponse, :supprimer_audio_consigne,
                :supprimer_image_au_clic,
                transcriptions_attributes: %i[id categorie ecrit audio _destroy]

  bouton_nouveau_dans_titre "admin.questions_clic_dans_image.titre.nouvelle"
  config.remove_action_item(:telechargement_xls)
  config.filters = false

  form partial: "form"

  index download_links: %i[xls]

  contenu_dans_titre do
    render BoutonDsfrComponent.new(
      admin_import_xls_path(type: QuestionClicDansImage::QUESTION_TYPE, model: "question",
                            redirect_to: admin_questions_clic_dans_image_path),
      tag: :a, type: :secondary, size: :sm
    ).with_content(t("admin.questions_clic_dans_image.titre.importer"))
  end

  action_item :exporter_question, only: :show do
    bouton_export_question_xls(resource)
  end

  show do
    render partial: "show"
  end

  controller do
    include ExportQuestionsXls

    helper_method :filtres_actifs

    def filtres_actifs
      @filtres_actifs ||= QuestionsClicDansImage::FiltresActifs.new(params[:q]&.to_unsafe_h).filtres
    end

    def set_question
      @question = Question.includes(transcriptions: :audio_attachment).find(params[:id])
    end
  end
end

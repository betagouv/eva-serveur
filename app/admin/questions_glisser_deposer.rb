ActiveAdmin.register QuestionGlisserDeposer do
  liste_dsfr

  includes :transcription_intitule

  before_action :set_question, only: %i[update]

  permit_params :libelle, :nom_technique, :description, :passable, :illustration,
                :supprimer_illustration, :supprimer_audio_modalite_reponse,
                :supprimer_audio_intitule, :supprimer_zone_depot, :zone_depot,
                :supprimer_audio_consigne, :demarrage_audio_modalite_reponse, :orientation,
                transcriptions_attributes: %i[id categorie ecrit audio _destroy],
                reponses_attributes: %i[id illustration intitule position type_choix position_client
                                        nom_technique _destroy]

  bouton_nouveau_dans_titre "admin.questions_glisser_deposer.titre.nouvelle"
  config.remove_action_item(:telechargement_xls)
  config.filters = false

  form partial: "form"

  contenu_dans_titre do
    render BoutonDsfrComponent.new(
      admin_import_xls_path(type: QuestionGlisserDeposer::QUESTION_TYPE, model: "question",
                            redirect_to: admin_questions_glisser_deposer_path),
      tag: :a, type: :secondary, size: :sm
    ).with_content(t("admin.questions_glisser_deposer.titre.importer"))
  end

  action_item :exporter_question, only: :show do
    bouton_export_question_xls(resource)
  end

  index download_links: %i[xls]

  show do
    render partial: "show"
  end

  controller do
    include ExportQuestionsXls

    helper_method :filtres_actifs

    def filtres_actifs
      @filtres_actifs ||= QuestionsGlisserDeposer::FiltresActifs.new(params[:q]&.to_unsafe_h).filtres
    end

    def set_question
      @question = Question.includes(transcriptions: :audio_attachment).find(params[:id])
    end
  end
end

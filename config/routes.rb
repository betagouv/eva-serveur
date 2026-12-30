Rails.application.routes.draw do
  active_admin_devise_config = ActiveAdmin::Devise.config.deep_merge(
    controllers: {
      sessions: 'eva/devise/sessions',
      passwords: 'eva/devise/passwords',
      confirmations: 'eva/devise/confirmations'
    },
    skip: [:registrations]
  )
  devise_for :comptes, active_admin_devise_config
  # Les routes d'inscription de Devise sont ignorées par le skip ci-dessus.
  # L'inscription passe par inscription/nouveau_compte ; la modification et la
  # suppression de son propre compte passent par admin/comptes.
  get '/admin', to: redirect('/admin/dashboard')

  get "pro_connect/logout" => "pro_connect#logout"
  get "pro_connect/auth" => "pro_connect#auth"
  get "pro_connect/callback" => "pro_connect#callback"
  get "demo" => "demo#show"
  post "demo/connect" => "demo#connect"
  get "cgu" => redirect("#{ENV['URL_SITE_VITRINE']}/condition-generales-dutilisation/")

  ActiveAdmin.routes(self)
  get '/admin/structures/:id', to: 'structures#show'

  mount ActionCable.server => '/cable'

  authenticate :compte, ->(o) { o.superadmin? } do
    mount Sidekiq::Web => '/sidekiq'
  end

  authenticate :compte, ->(o) { ! o.superadmin? } do
    get '/sidekiq', to: 'erreurs#forbidden'
  end

  root to: redirect('/admin/dashboard')

  namespace :inscription do
    resource :nouveau_compte, only: [:show, :create], controller: "nouveaux_comptes"
    resource :informations_compte, only: [:show, :update]
    resource :structure, only: [:show, :update]
    resource :recherche_structure, only: [:show, :update], controller: "recherche_structures"
    get :invitation_invalide, to: "invitations#invalide"
  end
  namespace :admin do
    resources :evaluations, only: %i[index show]
    resources :controle_syntheses_restitutions, only: :index
    resources :pdf_generations, only: :show

    # UI Kit routes (ordre alphabétique du chemin sous /ui_kit)
    get '/ui_kit', to: 'ui_kit#index'
    get '/ui_kit/badge', to: 'ui_kit#badge'
    get '/ui_kit/banniere_solutions_illettrisme', to: 'ui_kit#banniere_solutions_illettrisme'
    get '/ui_kit/barre_recherche', to: 'ui_kit#barre_recherche'
    get '/ui_kit/barre_segmentee', to: 'ui_kit#barre_segmentee'
    get '/ui_kit/bilan_eva_pro', to: 'ui_kit#bilan_eva_pro'
    get '/ui_kit/bouton', to: 'ui_kit#bouton'
    get '/ui_kit/bouton_copier', to: 'ui_kit#bouton_copier'
    get '/ui_kit/boutons_dsfr', to: 'ui_kit#boutons_dsfr'
    get '/ui_kit/card', to: 'ui_kit#card'
    get '/ui_kit/carte', to: 'ui_kit#carte'
    get '/ui_kit/carte_partage_code', to: 'ui_kit#carte_partage_code'
    get '/ui_kit/carte_v2', to: 'ui_kit#carte_v2'
    get '/ui_kit/chiffre_cle', to: 'ui_kit#chiffre_cle'
    get '/ui_kit/code', to: 'ui_kit#code'
    get '/ui_kit/details_evaluation', to: 'ui_kit#details_evaluation'
    get '/ui_kit/ellipse', to: 'ui_kit#ellipse'
    get '/ui_kit/evaluation_incomplete', to: 'ui_kit#evaluation_incomplete'
    get '/ui_kit/eva_pro_score', to: 'ui_kit#eva_pro_score'
    get '/ui_kit/header', to: 'ui_kit#header'
    get '/ui_kit/incontournables_etape_card', to: 'ui_kit#incontournables_etape_card'
    get '/ui_kit/info_bulle', to: 'ui_kit#info_bulle'
    get '/ui_kit/input', to: 'ui_kit#input'
    get '/ui_kit/lien', to: 'ui_kit#lien'
    get "/ui_kit/ligne_separation", to: "ui_kit#ligne_separation"
    get "/ui_kit/filtres_liste", to: "ui_kit#filtres_liste"
    get "/ui_kit/listes_deroulantes", to: "ui_kit#listes_deroulantes"
    get '/ui_kit/menu_actions', to: 'ui_kit#menu_actions'
    get '/ui_kit/mesure_chiffre_cle', to: 'ui_kit#mesure_chiffre_cle'
    get '/ui_kit/mise_en_avant', to: 'ui_kit#mise_en_avant'
    get '/ui_kit/modale_generation_pdf', to: 'ui_kit#modale_generation_pdf'
    get '/ui_kit/nom_anonymisable', to: 'ui_kit#nom_anonymisable'
    get "/ui_kit/onglets_liste", to: "ui_kit#onglets_liste"
    get '/ui_kit/panel', to: 'ui_kit#panel'
    get '/ui_kit/pastille', to: 'ui_kit#pastille'
    # get '/ui_kit/qcm', to: 'ui_kit#qcm'
    get '/ui_kit/referentiel_anlci', to: 'ui_kit#referentiel_anlci'
    get '/ui_kit/resultat', to: 'ui_kit#resultat'
    get '/ui_kit/score_arrows', to: 'ui_kit#score_arrows'
    # get '/ui_kit/sous_competence', to: 'ui_kit#sous_competence'
    get '/ui_kit/statut_campagne', to: 'ui_kit#statut_campagne'
    get '/ui_kit/statut_suivi', to: 'ui_kit#statut_suivi'
    get '/ui_kit/suivi_accompagnement_illettrisme', to: 'ui_kit#suivi_accompagnement_illettrisme'
    get '/ui_kit/tableau', to: 'ui_kit#tableau'
    get '/ui_kit/tag', to: 'ui_kit#tag'
    get '/ui_kit/texte_intro', to: 'ui_kit#texte_intro'
    get '/ui_kit/toggle', to: 'ui_kit#toggle'

    namespace :positionnement do
      resources :parties, only: [] do
        resource :reponses, only: [:show], defaults: { format: 'xls' }
      end
    end
    resources :questions do
      collection do
        post 'import_xls'
      end
    end
    resources :questionnaires do
      member do
        get :export_questions, only: [:show], defaults: { format: 'xls' }
      end
    end
  end

  match '404', via: :all, to: 'erreurs#not_found'
  match '500', via: :all, to: 'erreurs#internal_serveur_error'
  match '422', via: :all, to: 'erreurs#unprocessable_entity'

  scope '(pro)' do
    namespace :api do
      resources :beneficiaires, only: :show, param: :code_beneficiaire
      resources :campagnes, only: :show, param: :code_campagne,
        constraints: { code_campagne: /[^\/]+/ }, format: false
      resources :evaluations, only: [:show, :create, :update] do
        resource :fin, only: [:create], controller: 'evaluations/fins'
        resource :collections_evenements, only: [:create],
          controller: 'evaluations/collections_evenements'
      end
      resources :questionnaires, only: [:show]
      resources :evenements
    end
  end

  # Configuration avec préfixe /pro (pour compatibilité avec les anciennes URLs)
  get '/pro', to: redirect('/admin/dashboard')
  scope 'pro' do
    get '/admin', to: redirect('/admin/dashboard')
    get '/admin/*path', to: redirect { |params, request| "/admin/#{params[:path]}" }
    get '/*path', to: redirect { |params, request| "/#{params[:path]}" }
  end
end

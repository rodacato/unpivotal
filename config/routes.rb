Rails.application.routes.draw do
  resource :session, only: %i[new create destroy]
  resource :setup, only: %i[show create]
  get "auth/github/callback", to: "git_hub_logins#create"
  get "auth/failure", to: "git_hub_logins#failure"
  # OmniAuth answers this path before the routes when the login is on; a page from before a restart without it lands here.
  match "auth/github", to: "git_hub_logins#off", via: %i[get post]
  resource :sidebar, only: :update

  resource :search, only: %i[show create]
  resource :finder, only: :create
  resource :summary, only: :show
  resource :cycle, only: :show

  resources :projects, except: %i[index destroy] do
    resources :panels, only: :update
    resource :week, only: :update
    resource :pause, only: %i[create destroy]
    resource :archive, only: %i[create destroy], controller: "project_archives"
    resource :mark, only: %i[show update], controller: "project_marks"
    resource :logo, only: %i[update destroy], controller: "project_logos"
    resources :stories, only: :create
    # A story's page is found by the number it shows in its project (ADR 0006); its changes keep the id.
    get "stories/:number", to: "stories#show", as: :story_page
    resource :selection, only: :update
    resources :epics, only: %i[create update] do
      member do
        patch :move
        patch :bring
      end
    end
  end

  # The address by id, which every link used until the page moved to its number. It still opens it.
  get "stories/:id", to: "stories#by_id", as: nil

  resources :stories, only: :update do
    member do
      patch :start
      patch :finish
      patch :deliver
      patch :accept
      patch :reject
      patch :estimate
      patch :type
      patch :release_date
      patch :pull_request
      patch :move
      patch :project
      patch :epic
      patch :archive
      patch :restore
    end
    resources :notes, only: %i[create update], shallow: true
    resources :tasks, only: %i[create update destroy], shallow: true do
      patch :check, on: :member
    end
    resources :blockers, only: %i[create destroy], shallow: true
    resources :images, only: %i[create show destroy], shallow: true
    resource :label, only: %i[create destroy]
  end

  resources :imports, except: %i[index edit]

  resource :settings, only: :show
  resource :locale, only: :update
  resource :refresh, only: :update
  resources :spaces, only: %i[create update]
  post "weeks_off", to: "weeks_off#create", as: :weeks_off
  delete "weeks_off/:id", to: "weeks_off#destroy", as: :week_off
  resources :agents, only: %i[create show update] do
    member do
      patch :turn_off
      patch :turn_on
    end
    resources :tokens, only: %i[create destroy], controller: "agent_tokens", shallow: true
  end
  resource :export, only: :create

  resources :events, only: [] do
    patch :undo, on: :member
    patch :restore_text, on: :member
    patch :undo_all, on: :collection
  end

  # The only door of the agents. It answers no page, and no page leads here.
  # Rails must not read its body into parameters: what it cannot read, it writes whole in the log.
  match "mcp", via: %i[get post delete],
               to: ->(env) { McpController.action(:answer).call(env.merge("action_dispatch.request.request_parameters" => {})) }

  get "up" => "rails/health#show", as: :rails_health_check

  get "side_by_side" => "side_by_sides#show", as: :side_by_side

  # Addresses were in Spanish until December 2026. A page that the owner may have saved still opens, without its query.
  constraints id: /\d+/ do
    get "historias/:id", to: redirect("/stories/%{id}")
    get "proyectos/:id", to: redirect("/projects/%{id}")
    get "proyectos/:id/ajustes", to: redirect("/projects/%{id}/edit")
    get "equipo/:id", to: redirect("/agents/%{id}")
  end
  get "proyectos/nuevo", to: redirect("/projects/new"), as: nil
  get "lado-a-lado", to: redirect("/side_by_side"), as: nil
  get "resumen", to: redirect("/summary"), as: nil
  get "ajustes", to: redirect("/settings"), as: nil
  get "buscar", to: redirect("/search"), as: nil
  get "sesion/entrar", to: redirect("/session/new"), as: nil
  get "importar/archivo", to: redirect("/imports/new"), as: nil

  root "home#show"
end

Rails.application.routes.draw do
  resource :session, only: %i[new create destroy], path_names: { new: "entrar" }, path: "sesion"
  resource :setup, only: %i[show create], path: "configurar"
  get "auth/github/callback", to: "git_hub_logins#create"
  get "auth/failure", to: "git_hub_logins#failure"
  resource :sidebar, only: :update, path: "barra-lateral"

  resource :search, only: %i[show create], path: "buscar"
  resource :summary, only: :show, path: "resumen"

  resources :projects, except: %i[index destroy], path: "proyectos", path_names: { new: "nuevo", edit: "ajustes" } do
    resources :panels, only: :update, path: "paneles"
    resource :week, only: :update, path: "semana"
    resource :pause, only: %i[create destroy], path: "pausa"
    resources :stories, only: :create, path: "historias"
  end

  resources :stories, only: %i[show update], path: "historias" do
    member do
      patch :start, path: "empezar"
      patch :finish, path: "terminar"
      patch :deliver, path: "entregar"
      patch :accept, path: "aceptar"
      patch :reject, path: "rechazar"
      patch :estimate, path: "puntos"
      patch :type, path: "tipo"
      patch :release_date, path: "fecha"
      patch :move, path: "lugar"
      patch :archive, path: "archivar"
      patch :restore, path: "restaurar"
    end
    resources :notes, only: %i[create update], path: "notas", shallow: true
    resources :blockers, only: %i[create destroy], path: "bloqueos", shallow: true
  end

  resources :imports, except: %i[index edit], path: "importar", path_names: { new: "archivo" }

  resource :settings, only: :show, path: "ajustes"
  resources :spaces, only: %i[create update], path: "espacios"
  post "semanas-libres", to: "weeks_off#create", as: :weeks_off
  delete "semanas-libres/:id", to: "weeks_off#destroy", as: :week_off
  resources :agents, only: %i[create show update], path: "equipo" do
    member do
      patch :turn_off, path: "apagar"
      patch :turn_on, path: "encender"
    end
    resources :tokens, only: %i[create destroy], controller: "agent_tokens", shallow: true
  end
  resource :export, only: :create, path: "exportar"

  resources :events, only: [], path: "eventos" do
    patch :undo, on: :member, path: "deshacer"
  end

  # The only door of the agents. It answers no page, and no page leads here.
  # Rails must not read its body into parameters: what it cannot read, it writes whole in the log.
  match "mcp", via: %i[get post delete],
               to: ->(env) { McpController.action(:answer).call(env.merge("action_dispatch.request.request_parameters" => {})) }

  get "up" => "rails/health#show", as: :rails_health_check

  get "lado-a-lado" => "side_by_sides#show", as: :side_by_side
  root "home#show"
end

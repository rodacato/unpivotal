Rails.application.routes.draw do
  resource :session, only: %i[new create destroy], path_names: { new: "entrar" }, path: "sesion"

  get "up" => "rails/health#show", as: :rails_health_check

  root "home#show"
end

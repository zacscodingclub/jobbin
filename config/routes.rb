Rails.application.routes.draw do
  # Authentication routes
  resource :session
  resources :passwords, param: :token

  # Application routes
  root "dashboard#index"

  # Health check
  get "up" => "rails/health#show", as: :rails_health_check
end

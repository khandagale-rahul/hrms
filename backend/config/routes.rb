Rails.application.routes.draw do
  namespace :api, defaults: { format: :json } do
    resource :session, only: %i[show create destroy]
    resource :lookups, only: %i[show]
    resources :employees, only: %i[index show create update] do
      get :export, on: :collection, defaults: { format: :csv }
      resources :salaries, only: %i[index create]
      resource :separation, only: %i[create]
    end
  end
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Defines the root path route ("/")
  # root "posts#index"
end

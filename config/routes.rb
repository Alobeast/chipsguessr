Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Country borders for the map, simplified for display: GET /countries.geojson only.
  resources :countries, only: :index, format: true, constraints: { format: :geojson }

  # One game per browser, kept in the session: POST /game starts (or replaces) it,
  # POST /game/guess plays its current round (the result comes back as a Turbo Stream).
  resource :game, only: :create do
    post :guess
  end

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # The current round, the summary of a finished game, or a Play button.
  root "games#show"
end

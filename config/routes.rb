Rails.application.routes.draw do
  # Devise routes for user authentication
  devise_for :users

  # Application routes
  root 'dashboard#index'

  resources :bookings do
    member do
      patch :check_in
      patch :check_out
      patch :cancel
      patch :no_show
      get   :statement
    end

    resources :payments, only: [:create] do
      member { get :receipt }
    end
  end

  resources :guests

  get '/availability', to: 'availability#index', as: :availability
  get '/arrivals',     to: 'arrivals#index',     as: :arrivals

  resources :rooms do
    collection { get :grid }
    member do
      patch :update_status
    end
  end

  # Staff role management — admin only
  resources :staff, only: [:index, :new, :create, :edit, :update]

  namespace :admin do
    resources :hotels
    resources :users
  end

  # Payments — daily report (admin/manager only)
  get '/payments/daily_report', to: 'payments#daily_report', as: :payments_daily_report

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
end

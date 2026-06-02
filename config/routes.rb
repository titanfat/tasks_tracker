Rails.application.routes.draw do
  mount Rswag::Ui::Engine => "/api-docs"
  mount Rswag::Api::Engine => "/api-docs"

  root "home#index"

  namespace :api do
    namespace :v1 do
      resources :tags, only: %i[index create update destroy]
      resources :tasks, only: %i[index show create update destroy] do
        patch "occurrences/:date", to: "task_occurrences#update"
        post "tags/:tag_id", to: "task_tags#create"
        delete "tags/:tag_id", to: "task_tags#destroy"
      end
    end
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check
end

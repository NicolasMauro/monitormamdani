Rails.application.routes.draw do
  # The old site served its logo and favicon here. Keep those URLs working.
  get "/assets/Mamdani-min.jpg", to: redirect("/logo.jpg", status: 301)
  get "/favicon.ico", to: redirect("/logo.jpg", status: 301)
  get "up" => "rails/health#show", as: :rails_health_check

  # One canonical host: www.monitormamdani.com -> monitormamdani.com (301, path and query kept).
  constraints(host: /\Awww\./) do
    match "(*path)", via: :all, to: redirect(status: 301) { |_params, req| "https://#{req.host.delete_prefix('www.')}#{req.fullpath}" }
  end

  root "pages#home"
  resources :promises, only: %i[index show], param: :slug, controller: "pledges"
  get "markets" => "markets#index"
  get "311" => "city#three11", as: :three11
  get "social" => "social#index"
  get "city-hall" => "press#index", as: :city_hall
  resources :weekly, only: %i[index show], param: :slug, controller: "weekly_posts"
  get "methodology" => "pages#methodology"
  get "about" => "pages#about"
  get "contact" => "pages#contact"
  get "privacy" => "pages#privacy"
  post "subscribe" => "signups#create"

  get "sitemap.xml" => "seo#sitemap", defaults: { format: :xml }
  get "feed.xml" => "seo#feed", defaults: { format: :xml }
  get "robots.txt" => "seo#robots", defaults: { format: :text }
  get "llms.txt" => "seo#llms", defaults: { format: :text }

  namespace :admin do
    get "/" => "dashboard#show"
    get "signups.csv" => "dashboard#signups", defaults: { format: :csv }
  end
end

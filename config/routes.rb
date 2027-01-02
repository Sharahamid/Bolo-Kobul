Rails.application.routes.draw do
  mount ActionCable.server => "/cable"
  devise_for :admin_users, ActiveAdmin::Devise.config
  ActiveAdmin.routes(self)
  post '/shaheer10inara20/send_admin_message', to: 'admin/messages#send_message'

  # Only allow authenticated users to get access
  # to the Sidekiq web interface
  require 'sidekiq/web'
  authenticate :admin_user do
    mount Sidekiq::Web => '/sidekiq'
  end

  devise_for :users, controllers: {
      sessions: 'users/sessions',
      registrations: 'users/registrations',
      passwords: 'users/passwords',
      omniauth_callbacks: 'users/omniauth_callbacks'
  }
  get  'users/social-signup', to: 'users/social_signups#new', as: :new_social_signup
  post 'users/social-signup', to: 'users/social_signups#create', as: :social_signup

  # For details on the DSL available within this file, see https://guides.rubyonrails.org/routing.html
  root 'home#landing'
  # Short addresses for sharing the site in one language: bolokobul.com/bn and /en
  get '/bn', to: redirect('/?locale=bn')
  get '/en', to: redirect('/?locale=en')
  # A shared one-page biodata (no login needed; the link expires after 30 days)
  get '/b/:token', to: 'biodata_shares#show', as: :biodata_share
  get '/about', to: 'home#about', as: 'about'
  get '/matches-preview', to: 'home#preview_matches', as: 'preview_matches'
  get '/matches-preview/photo/:token.jpg', to: 'home#preview_photo', as: 'preview_photo', constraints: { token: /[0-9a-f]{24}/ }, format: false
  get '/contact', to: 'home#contact', as: 'contact'
  # Businesses apply (and pay) for the Wedding Shopping List
  get '/advertise', to: 'listings#new', as: 'advertise'
  # Basics step: read an uploaded biodata and fill the form
  post '/biodata/read', to: 'biodata#read', as: 'biodata_read'
  # Message from the team pop-up: "OK" / its button
  post '/team_message/seen', to: 'team_messages#seen', as: 'team_message_seen'
  post '/advertise', to: 'listings#create'
  # Public page explaining how to delete an account (linked from the Google Play listing)
  get '/delete-account', to: 'home#delete_account', as: 'delete_account_info'
  get '/child-safety', to: 'home#child_safety', as: 'child_safety'
  get '/.well-known/assetlinks.json', to: 'asset_links#show', format: false
  get '/sitemap.xml', to: 'sitemaps#show', format: false, defaults: { format: :xml }
  match '/use_reference', to: 'home#use_reference', as: 'reference', via: [:get, :patch]
  
  resources :push_subscriptions, only: [:create] do
    post :test, on: :collection
  end
  delete 'push_subscriptions', to: 'push_subscriptions#destroy'

  # Short links used in SMS (see ShortLinksController)
  get 'p/:id', to: 'short_links#profile', as: :short_profile
  get 'c/:id', to: 'short_links#chat', as: :short_chat

  resources :messages, only: [:index, :create] do
    member do
      get :profile
      post :react
    end
    collection do
      post :read
      get :since
      get :reactions
    end
  end

  resources :users, shallow: true, only: %i[index show] do
    collection do
      get :notifications
      post :mark_notification_read
      post :mark_all_notifications_read
      patch :update_referral_code
      get :next_unread_notification
      # Welcome cards seen; daily nudges on/off
      post :welcome_seen
      patch :toggle_nudges
    end
    member do
      get :show_verify
      post :verify
      post :resend
      # Opening the resend address as a page (e.g. a link that lost its script) goes back to
      # the code page instead of "not found"; only the button sends a new code
      get :resend, to: redirect(status: 302) { |params, _| "/users/#{params[:id]}/show_verify" }
      get :change_password
      patch :update_password
      patch :deactivate_account
      patch :activate_account
      post :request_deletion
      patch :cancel_deletion
      patch :toggle_text_alert
      patch :toggle_advanced_search
    end
  end

  # BK+ membership: what it gives, and the list of members who saved you
  get 'bk-plus', to: 'bk_plus#show', as: :bk_plus
  get 'bk-plus/saved-you', to: 'bk_plus#saved_you', as: :bk_plus_saved_you
  get 'bk-plus/viewed-you', to: 'bk_plus#viewed_you', as: :bk_plus_viewed_you

  resources :orders, except: %i[edit update destroy] do
    member do
      post :success
      post :fail
      post :cancel
    end
  end

  resources :partner_preferences, only: %i[index show new create edit update] do
  end

  resources :profile_reports, only: %i[index create]
  resources :saved_searches, only: [:create, :destroy] do
    get :run, on: :member
  end
  get  'weekly-email/unsubscribe', to: 'weekly_emails#unsubscribe', as: :weekly_email_unsubscribe
  post 'weekly-email/unsubscribe', to: 'weekly_emails#unsubscribe'
  post 'weekly-email/resubscribe', to: 'weekly_emails#resubscribe', as: :weekly_email_resubscribe
  resources :marriage_profiles, only: %i[index show new create edit update] do
    collection do
      get :blocked_profiles
      get :pending_profiles
      get :refferel_code
    end
    member do
      get :profile_info
      get :dashboard
      get :switch
      get :edit_about
      patch :update_about
      post :send_request
      patch :accept_request
      patch :reject_request
      patch :cancel_request
      patch :block_profile
      patch :unblock_profile
      patch :hide_profile
      patch :unhide_profile
      patch :change_profile
      patch :change_photo
      get :search_page
      get :search
      post :search
    end
  end

  resources :advertiser_profiles, only: %i[show new create]
  resources :occupations, only: %i[new create edit update destroy]
  resources :appearances, only: %i[new create edit update]
  resources :family_members, only: %i[new create edit update destroy]
  resources :marriage_informations, only: %i[new create edit update]
  resources :life_styles, only: %i[new create edit update]
  resources :hobbies_and_interests, only: %i[new create edit update]
  resources :cultural_values, only: %i[new create edit update]
  resources :academic_informations, only: %i[new create edit update destroy]
  resources :favourites, only: %i[index create] do
    collection do
      delete :remove
    end
  end

  resources :blogs, only: %i[index show create]
  get 'blogs/new', to: redirect('/blogs') # old links
  resources :market_places, only: %i[index show]
  resources :terms_of_uses, only: %i[index]
  resources :privacy_policies, only: %i[index]
  resources :faqs, only: %i[index]
  resources :assisted_services, only: %i[show]
  get 'assisted_services', to: redirect('/') # the list lives in the Assisted Services menu
  resources :precautionary_measures, only: %i[index]
  resources :process_flows, as: :how_it_works, path: :how_it_works, only: %i[index]
  resources :customer_supports, only: %i[index new create] do
    resources :customer_support_replies, only: [:create], path: "replies"
  end
  resources :privacy_settings, only: %i[index show] do
    member do
      put :toggle_update
    end
  end

  resources :chat_friendships, only: [] do
    collection do
      get :pending_chat_profiles
    end
    member do
      post :send_request
      patch :accept_request
      patch :reject_request
    end 
  end
end

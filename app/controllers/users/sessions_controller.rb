# frozen_string_literal: true

class Users::SessionsController < Devise::SessionsController
  # Log out must always work. A page left open from before another account signed in
  # (another tab, or the app) carries an out-of-date security code; checking it here only
  # led to a refused log-out and a "page had expired" message. Skipping the check for
  # log-out is safe: the worst a forged request could do is log someone out.
  skip_forgery_protection only: :destroy
  # before_action :configure_sign_in_params, only: [:create]

  # GET /resource/sign_in
  # There is no separate login page: the home page opens its login box (login=1). The
  # page the member wanted (e.g. the dashboard from an email button) is remembered, so
  # after logging in they go straight there.
  def new
    flash.keep
    redirect_to root_path(login: 1)
  end

  # POST /resource/sign_in
  def create
    unless params.has_key? :user
      respond_to do |format|
        flash[:danger] = 'Invalid request'
        format.js
        format.html { redirect_back(fallback_location: "/") }
      end
      return
    end

    resource = User.find_for_database_authentication(email: params[:user][:login]) ||  User.find_for_database_authentication(phone_number: params[:user][:login])
    respond_to do |format|
      if resource.present? && resource.valid_password?(params[:user][:password])
        if resource.active_for_authentication?
          sign_in :user, resource
          # Stay signed in: 3 days on the website, until signing out in the installed app
          Current.remember_in_app = params[:app_mode] == '1'
          Devise::Hooks::Proxy.new(warden).remember_me(resource)
          flash[:success] = 'Signed in successfully.'
          format.js
          format.html { redirect_to after_sign_in_path_for(resource) }
        else
          format.js
          format.html { redirect_to show_verify_user_path(resource) }
        end
      else
        flash[:danger] = 'Invalid email or password.'
        format.js
        format.html { redirect_back(fallback_location: "/") }
      end
    end
  end

  # DELETE /resource/sign_out
  # def destroy
  #   super
  # end

  # protected

  # If you have extra params to permit, append them to the sanitizer.
  # def configure_sign_in_params
  #   devise_parameter_sanitizer.permit(:sign_in, keys: [:attribute])
  # end
end

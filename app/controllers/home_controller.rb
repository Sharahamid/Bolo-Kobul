class HomeController < ApplicationController
  before_action :authenticate_user!, 
  :check_current_active_profile, 
  :check_preference, except: [:landing, :about, :contact, :use_reference, :delete_account, :child_safety, :preview_matches, :preview_photo]

  # The match preview shows real (blurred) members: limit how often one connection can ask
  rate_limit to: 40, within: 10.minutes, only: :preview_matches, with: lambda {
    redirect_to root_path, notice: 'Please register to see more matches.'
  }

  def landing
    # Signed-in members (opening the app, or tapping the logo) go straight to their
    # dashboard instead of the sign-up page
    if user_signed_in?
      flash.keep
      # Keep the Play Store app marker (see the layout) on the way to the dashboard
      return redirect_to(%w[play app].include?(params[:source]) ? "#{user_homepage(current_user)}?source=#{params[:source]}" : user_homepage(current_user))
    end

    @user = User.new
    @success_stories = Blog.approved.success_story
  end

  # Visitors: a few real matches for "I'm looking for a bride aged 24 to 30…", photos blurred,
  # with a button to register for more
  # A blurred photo for the match preview (made by PreviewMatches; never the real photo)
  def preview_photo
    path = PreviewMatches.blurred_file(params[:token])
    return head(:not_found) unless path

    expires_in 1.day, public: true
    send_file path, type: 'image/jpeg', disposition: 'inline'
  end

  def preview_matches
    return redirect_to(user_homepage(current_user)) if user_signed_in?

    @looking_for = params[:looking_for] == 'groom' ? 'groom' : 'bride'
    @age_from = (params[:age_from].presence || 22).to_i.clamp(18, 70)
    @age_to = (params[:age_to].presence || 30).to_i.clamp(@age_from, 75)
    @religion = params[:religion] if MarriageProfile.religions.key?(params[:religion].to_s)
    @location = params[:location] if params[:location].present? && District.exists?(name: params[:location])
    @profiles = PreviewMatches.find(looking_for: @looking_for, age_from: @age_from, age_to: @age_to,
                                    religion: @religion, location: @location)
  end

  def about
    @about_content = About.all.order(:display_order)
  end

  def delete_account
  end

  # Child Safety Standards (required by Google Play for dating and social apps)
  def child_safety
  end

  def contact
    @contact = Contact.last
  end



  def use_reference
    @user = current_user
    @logged_in = current_user.present?
    if request.patch?
      if @logged_in
        earning_bf_response = params[:referral_code].present? ?
          @user.earn_bf_by_reference(params[:referral_code]) :
          'Empty promo code is not allowed'
        redirect_back fallback_location: root_path, notice: earning_bf_response
      else
        if params[:referral_code].present?
          session[:pending_referral_code] = params[:referral_code]
          redirect_to new_user_registration_path
        else
          @referral_error = 'Please enter a referral code'
        end
      end
    end
  end
end

class UsersController < ApplicationController
  before_action :authenticate_user!, except: [:index, :show_verify, :verify, :resend]
  before_action :set_user, only: [:show_verify, :verify, :resend]
  # Opening the notifications page counts as reading them: the new ones still show with the
  # gold mark this time (so the member sees what is new), and are marked read for next time
  def index
    @user = User.new
    render 'home/landing'
  end

  def show_verify
  end

  def verify
    # Already-verified accounts log in with their password, never with a code
    return redirect_to(root_path, notice: 'Your account is already verified. Please log in.') if @user.verified?

    case @user.check_otp(params[:token])
    when :ok
      @user.clear_otp!
      @user.update(verified: true)
      UserAccountMailer.with(user: @user).registration.deliver_later
      @user.welcome_notification!
      sign_in(:user, @user)
      Devise::Hooks::Proxy.new(warden).remember_me(@user) # signed in for 3 days
      redirect_to after_sign_in_path_for(@user)
    when :expired
      redirect_to show_verify_user_path(@user), notice: 'This code has expired. Please request a new code.'
    when :too_many_attempts
      redirect_to show_verify_user_path(@user), notice: 'Too many incorrect attempts. Please request a new code.'
    else
      redirect_to show_verify_user_path(@user), notice: 'Incorrect code, please try again'
    end
  end

  def resend
    return redirect_to(root_path, notice: 'Your account is already verified. Please log in.') if @user.verified?

    if @user.otp_resend_allowed?
      if @user.send_otp
        notice = @user.otp_sent_by == :email ? "We couldn't text your code just now, so we've emailed it to #{@user.email}. Please check your inbox (and spam folder)." : 'Verification code re-sent'
        redirect_to show_verify_user_path(@user), notice: notice
      else
        redirect_to show_verify_user_path(@user), notice: "We couldn't send the code just now. Please try again in a minute."
      end
    else
      redirect_to show_verify_user_path(@user), notice: 'Please wait a minute before requesting another code.'
    end
  end

  # The 3-card welcome was seen (shown only once per member)
  def welcome_seen
    current_user.update_column(:welcome_seen_at, Time.current) if current_user.welcome_seen_at.nil?
    head :no_content
  end

  # Daily friendly nudges ("new matches this week") on or off
  def toggle_nudges
    current_user.update_column(:nudges_enabled, !current_user.nudges_enabled)
    respond_to do |format|
      format.html { redirect_back fallback_location: notifications_users_path, notice: current_user.nudges_enabled ? t('bkx.nudges.on_notice') : t('bkx.nudges.off_notice') }
      format.json { render json: { enabled: current_user.nudges_enabled } }
    end
  end

  def notifications
    @notifications = current_user.notifications
  end


  def mark_notification_read
    @notification = current_user.notifications.find_by(id: params[:notification_id])

    @notification && @notification.mark_read
    @notifications = current_user.notifications.order(:is_read, created_at: :desc)
    @count = @notifications.unread.count > 0 ? @notifications.unread.count : nil
    respond_to do |format|
      # The page sets every bell counter from this real number
      format.json { render json: { count: @notifications.unread.count } }
      format.js
      format.html { head :ok }
    end
  end

  # "Mark all as read" button on the notifications page. Opening the page no longer
  # marks anything: each notification turns read only when it is tapped.
  def mark_all_notifications_read
    current_user.notifications.unread.update_all(is_read: true)
    respond_to do |format|
      format.json { render json: { ok: true } }
      format.html { redirect_to notifications_users_path }
    end
  end

  def change_password
    @user = current_user
  end

  def update_password
    @user = User.find_by(id: current_user.id)
    if @user.update_with_password(password_params)
      bypass_sign_in @user
      redirect_back fallback_location: root_path, notice: 'Password Changed Successfully'
    else
      redirect_back fallback_location: root_path, notice: "#{@user.errors.full_messages.first}"
    end
  end

  def deactivate_account
    @user = User.find_by(id: current_user.id)
    if @user&.update(deactivated: true)
      redirect_back fallback_location: root_path, notice: 'Deactivated Successfully'
    else
      redirect_back fallback_location: root_path, notice: "#{@user.errors.full_messages.first}"
    end
  end

  def activate_account
    @user = User.find_by(id: current_user.id)
    # Activating the account also cancels a pending deletion
    if @user&.update(deactivated: false, deletion_requested_at: nil)
      redirect_back fallback_location: root_path, notice: 'Activated Successfully'
    else
      redirect_back fallback_location: root_path, notice: "#{@user.errors.full_messages.first}"
    end
  end

  # "Delete my account": hides the account now and erases it after 30 days
  def request_deletion
    unless params[:confirm_deletion] == '1' && current_user.valid_password?(params[:password].to_s)
      return redirect_back(fallback_location: privacy_settings_path,
                           notice: 'Please enter your correct password and tick the box to confirm.')
    end

    current_user.request_deletion!
    UserAccountMailer.with(user: current_user).deletion_scheduled.deliver_later if current_user.email.present?
    AdminSupportMailer.account_deletion_requested(current_user).deliver_later
    redirect_back fallback_location: privacy_settings_path,
                  notice: "Your account will be deleted on #{current_user.deletion_date.strftime('%-d %B %Y')}. You can cancel any time before then."
  end

  def cancel_deletion
    current_user.cancel_deletion!
    redirect_back fallback_location: root_path, notice: 'Deletion canceled. Welcome back! Your account is active again.'
  end

  def toggle_text_alert
    @user = User.find_by(id: current_user.id)
    if @user.text_alert == "off"
      @text_alert_butterflies = ButterflyConfig.last.present? ?
                                    ButterflyConfig.last.text_alert_butterflies : 0
      if @user.butterfly_number.to_i >= @text_alert_butterflies
        @user.butterfly_number = @user.butterfly_number - @text_alert_butterflies
        @user.text_alert = "on"
        if @user.save
          redirect_to privacy_settings_path(butterfly: "animate"),
                      notice: "Text Alert Activated"
        else
          redirect_back fallback_location: root_path,
                        notice: "#{@user.errors.full_messages.first}"
        end
      else
        redirect_for_more_butterflies("You don't have enough Butterflies for this!", flash_type: :notice)
      end
    else
      @user.text_alert = "off"
      if @user.save
        redirect_to privacy_settings_path,
                    notice: "Text Alert Deactivated"
      else
        redirect_back fallback_location: root_path,
                      notice: "#{@user.errors.full_messages.first}"
      end
    end
  end

  def toggle_advanced_search
    @user = User.find_by(id: current_user.id)
    if @user.advanced_search == "disabled"
      @adv_search_butterflies = ButterflyConfig.last.present? ?
                                    ButterflyConfig.last.adv_search_butterflies : 0
      if @user.butterfly_number.to_i >= @adv_search_butterflies
        @user.butterfly_number = @user.butterfly_number - @adv_search_butterflies
        @user.advanced_search = "enabled"
        if @user.save
          if params[:from] == 'search'
            redirect_to search_page_marriage_profile_path(current_active_profile), notice: I18n.t('search.adv_enabled')
          else
            redirect_to privacy_settings_path(butterfly: "animate"),
                        notice: "Advanced Search Enabled"
          end
        else
          redirect_back fallback_location: root_path,
                        notice: "#{@user.errors.full_messages.first}"
        end
      else
        redirect_for_more_butterflies("You don't have enough Butterflies for this!", flash_type: :notice)
      end
    else
      @user.advanced_search = "disabled"
      if @user.save
        if params[:from] == 'search'
          redirect_to search_page_marriage_profile_path(current_active_profile), notice: I18n.t('search.adv_disabled')
        else
          redirect_to privacy_settings_path,
                      notice: "Advanced Search Disabled"
        end
      else
        redirect_back fallback_location: root_path,
                      notice: "#{@user.errors.full_messages.first}"
      end
    end
  end

  def update_referral_code
    user = current_user
    earning_bf_response = params[:user][:refferel_promo_code].present? ?
                              user.earn_bf_by_reference(params[:user][:refferel_promo_code]) :
                              'Empty promo code is not allowed'
    redirect_back fallback_location: root_path, notice: earning_bf_response
  end

  def next_unread_notification
    exclude_ids = params[:exclude_ids].to_s.split(',').map(&:to_i)
    @notification = current_user.notifications
      .where(is_read: false)
      .where.not(id: exclude_ids)
      .order(created_at: :asc)
      .first
    if @notification
      render partial: 'users/notification',
             locals: { notification: @notification, pinned: true },
             layout: false
    else
      render plain: ''
    end
  end

  private

  def password_params
    params.require(:user).permit(:password, :password_confirmation, :current_password)
  end

  def set_user
    @user = User.find_by(slug: params[:id])
    # An old or mistyped code link (e.g. the sign-up was started again, or the account was
    # removed): go back to the home page instead of showing an error page
    return if @user
    redirect_to root_path, notice: 'This sign-up link is no longer valid. Please sign up again or log in.'
  end
end

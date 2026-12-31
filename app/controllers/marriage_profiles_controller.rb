class MarriageProfilesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_marriage_profile, only: [:edit_about, :update_about, :edit,
                                              :update, :profile_info, :show,
                                              :change_profile, :change_photo,
                                              :send_request, :accept_request,
                                              :cancel_request, :reject_request,
                                              :block_profile,
                                              :unblock_profile, :hide_profile, :unhide_profile, :switch,
                                              :dashboard, :search_page, :search]
  before_action :require_own_profile, only: [:edit_about, :update_about, :edit, :update,
                                            :change_profile, :change_photo, :switch,
                                            :dashboard, :search_page, :search]
  before_action :check_current_active_profile, :check_preference, except: [:new, :create]
  before_action :require_profile_ready_for_kobul, only: :send_request

  def index
    @marriage_profile = MarriageProfile.new
    render 'new'
  end

  def show
    profile_info
    render :profile_info unless performed?
  end

  def dashboard
  end

  def profile_info
    if current_active_profile && current_active_profile.id != @marriage_profile.id && current_active_profile.blocked_with?(@marriage_profile)
      flash[:warning] = 'This profile is not available.'
      return redirect_to(user_homepage(current_user))
    end
    if current_active_profile&.id != @marriage_profile.id && current_user
      key = "profile_views_#{@marriage_profile.id}"
      Rails.cache.write(key, (Rails.cache.read(key) || 0) + 1, expires_in: 8.days)
      ProfileView.record!(current_active_profile, @marriage_profile) # for "Who viewed you" (BK+)
      @marriage_profile.calculate_matching_percentage!(current_active_profile) if current_active_profile
    end
  end

  def switch
    session[:marriage_profile_id] = @marriage_profile.id if @marriage_profile.present?
    redirect_to profile_info_marriage_profile_path(@marriage_profile)
  end

  def search_page
    @matches = SearchService.with_params(params, @marriage_profile.id)
    add_match_percentages(@matches)
  end

  def search
    @matches = SearchService.with_params(params, @marriage_profile.id)
    add_match_percentages(@matches)
  end

  def new
    @marriage_profile_count = current_user.marriage_profiles.count
    @max_marriage_profiles = ButterflyConfig.last.present? ?
                              ButterflyConfig.last.max_marriage_profiles : 5
    if @marriage_profile_count >= @max_marriage_profiles
      redirect_back fallback_location: root_path,
                    notice: 'You have already reached the maximum number of
                            profiles one can create for others!'
    else
      # Back from the Preference step: show the Basics already saved (with the document)
      # instead of an empty form. "Start a new profile" (?fresh=1) gives an empty form.
      @resuming = (pending_profile unless params[:fresh].present?)
      @marriage_profile = @resuming || MarriageProfile.new(user: current_user)
      @marriage_profile.name = current_user.name if @resuming.nil? && @marriage_profile.own_name_locked?
      apply_signup_answers(@marriage_profile) if @resuming.nil?
      # Always ask the server again on Back, so the saved details show
      response.headers['Cache-Control'] = 'no-store'
    end
  end

  def create
    # Going Back from the Preference step and pressing Next again sends this form a second
    # time: update the profile made a moment ago instead of creating another one (which
    # would fail with "NID or passport has already been taken")
    resumed = pending_profile if params[:resume_profile_id].present? && params[:resume_profile_id].to_s == pending_profile&.id.to_s
    @marriage_profile = resumed || profile_awaiting_preferences || current_user.marriage_profiles.build
    @marriage_profile.assign_attributes(marriage_profile_params)
    keep_biodata_details(@marriage_profile)
    if @marriage_profile.save
      fill_from_biodata(@marriage_profile)
      session.delete(:signup_prefill)
      session[:marriage_profile_id] = @marriage_profile.id
      redirect_to new_partner_preference_path
    else
      render 'new'
    end
  end

  def edit_about
  end

  def update
    respond_to do |format|
      if @marriage_profile.update(marriage_profile_params)
        format.js { flash[:notice] = "Basic information updated successfully" }
      else
        format.js { flash[:notice] = "#{@marriage_profile.errors.full_messages.first}" }
      end
    end
  end

  def change_profile
    respond_to do |format|
      if @marriage_profile.update(marriage_profile_params)
        format.js { @photo_saved = true; flash.now[:notice] = "Photo uploaded successfully!" }
      else
        format.js { flash[:notice] = "#{@marriage_profile.errors.full_messages.first}" }
      end
    end
  end

  def change_photo
    respond_to do |format|
      if @marriage_profile != current_active_profile
        format.js { flash[:notice] = "Permission denied!" }
      elsif @marriage_profile.update(params.require(:marriage_profile).permit(:photo_1, :photo_2, :photo_3, :profile_image))
        format.js { @photo_saved = true; flash.now[:notice] = "Photo uploaded successfully!" }
      else
        format.js { flash[:notice] = "#{@marriage_profile.errors.full_messages.first}" }
      end
    end
  end

  # def change_profile
  #   respond_to do |format|
  #     if params[:profile_image].present?
  #       @marriage_profile.update(profile_image: params[:profile_image], crop_x: params[:crop_x], crop_y: params[:crop_y], crop_w: params[:crop_w], crop_h: params[:crop_h])
  #       p 'controller'
  #       p @marriage_profile.crop_x
  #       format.js { @photo_saved = true; flash.now[:notice] = "Photo uploaded successfully!" }
  #     else
  #       format.js { flash[:notice] = "#{@marriage_profile.errors.full_messages.first}" }
  #     end
  #     # @marriage_profile = current_active_profile
  #     # format.js
  #     # format.html
  #   end
  # end

  def update_about
    respond_to do |format|
      if @marriage_profile.update(marriage_profile_params)
        format.js { flash[:notice] = "About yourself updated successfully" }
      else
        format.js { flash[:error] = "#{@marriage_profile.errors.full_messages.first}" }
      end
    end
  end

  # The edit form opens inside the profile page. Opening /edit directly (for example
  # from the weekly "Your profile was viewed" notification) goes to the profile page.
  def edit
    respond_to do |format|
      format.js
      format.html { redirect_to profile_info_marriage_profile_path(@marriage_profile) }
    end
  end

  def send_request

    existing = Friendship.find_by(friendable_id: current_active_profile.id, friend_id: @marriage_profile.id) ||
               Friendship.find_by(friendable_id: @marriage_profile.id, friend_id: current_active_profile.id)
    if existing.present?
      flash[:notice] = "You already have a connection with this profile!"
      redirect_back(fallback_location: "/") && return
    end

    Rails.cache.delete(RecommendationService.cache_key(current_active_profile))
    if current_active_profile.has_bfly_for_profile_view?
      sending_request = current_active_profile.friend_request(@marriage_profile)
      if sending_request.present?
        current_active_profile.block_butterflies
        KobulEvent.record!(:sent, current_active_profile, @marriage_profile)
        current_user.notifications.create(
          content: "Your Kobul has been sent successfully. We will notify you as soon as they respond. <a href='#{profile_info_marriage_profile_path(@marriage_profile)}' style='color:#FFB627;font-weight:600;'>View Profile</a>",
          notifiable: @marriage_profile,
          will_email: false,
          will_sms: false
        )
        KobulOneMailer.with(user: current_user, profile: @marriage_profile).send_request.deliver_later
        SmsService.call(
          current_user.phone_number.to_s,
          "Your Kobul has been sent! We will let you know as soon as they respond. bolokobul.com",
          kind: :kobul1_sent
        )

        @marriage_profile.user.notifications.create(
          content: "A butterfly has fluttered your way! Someone is interested in getting to know you. <a href='#{profile_info_marriage_profile_path(current_active_profile)}' style='color:#FFB627;font-weight:600;'>See Who</a>",
          notifiable: @marriage_profile,
          will_email: false,
          will_sms: false
        )
        KobulOneMailer.with(user: @marriage_profile.user, profile: current_active_profile).receive_request.deliver_later
        SmsService.call(
          @marriage_profile.user.phone_number.to_s,
          "Good news! Someone sent you a Kobul. See their profile: #{SmsText.profile_link(current_active_profile)}",
          kind: :kobul1_received
        )
      end
      # Favourites stay put after a Kobul - only the member removes them
      flash[:notice] = "Your Kobul has been sent successfully"
      session[:butterfly] = "animate"
      flash[:bk_push_moment] = true # good moment to offer phone alerts
      redirect_back(fallback_location: "/")
    else
      redirect_for_more_butterflies("You don't have enough butterflies! You can purchase more.")
    end
  end

  def accept_request
    # Only the receiver can accept, and only while the Kobul is still unanswered
    friendship = Friendship.find_by(friendable: @marriage_profile, friend: current_active_profile, status: :pending)

    unless friendship.present?
      flash[:alert] = "No pending request"
      return redirect_to(dashboard_marriage_profile_path(current_active_profile))
    end

    unless current_active_profile.has_bfly_for_profile_view?
      return redirect_for_more_butterflies("You don't have enough butterflies! You can purchase more.")
    end

    friendship.accept! if friendship.respond_to?(:accept!)
    KobulEvent.record!(:accepted, @marriage_profile, current_active_profile)
    # Accepting a Kobul opens the chat for both members (no 2nd Kobul)
    current_active_profile.open_chat_with!(@marriage_profile)

      current_active_profile.use_butterflies
      @marriage_profile.use_with_blocked_butterflies if @marriage_profile.respond_to?(:use_with_blocked_butterflies)

      current_user.notifications.create(
        content: "You accepted #{@marriage_profile.unique_id}'s Kobul. You can now <a href='#{profile_message_path(@marriage_profile)}' style='color:#FFB627;font-weight:600;'>Start Chatting</a>. Your name and number stay hidden.",
        notifiable: @marriage_profile,
        will_email: false,
        will_sms: false
      )

      KobulOneMailer.with(user: current_user, profile: @marriage_profile).accept_request.deliver_later
      SmsService.call(
        current_user.phone_number.to_s,
        "You accepted a Kobul. You can now chat safely with #{@marriage_profile.unique_id}: #{SmsText.chat_link(@marriage_profile)} Your name and number stay hidden.",
        kind: :kobul1_you_accepted
      )

      @marriage_profile.user.notifications.create(
        content: "Good news! #{current_active_profile.unique_id} has accepted your Kobul. You can now <a href='#{profile_message_path(current_active_profile)}' style='color:#FFB627;font-weight:600;'>Start Chatting</a>. Your name and number stay hidden. 💛",
        notifiable: @marriage_profile,
        will_email: false,
        will_sms: false
      )

      KobulOneMailer.with(user: @marriage_profile.user, profile: current_active_profile).get_acceptance.deliver_later
      SmsService.call(
        @marriage_profile.user.phone_number.to_s,
        "Good news! Your Kobul was accepted. Start chatting: #{SmsText.chat_link(current_active_profile)} Your name and number stay hidden.",
        kind: :kobul1_accepted
      )
     
      flash[:notice] = "Kobul accepted! You can now chat."
      flash[:bk_push_moment] = true
      redirect_to profile_message_path(@marriage_profile, butterfly: "animate")
  end

  def reject_request
    # Only the receiver can decline, and only while the Kobul is still waiting. Without this
    # check the address could be called again and again (charging or messaging the sender).
    unless Friendship.exists?(friendable: @marriage_profile, friend: current_active_profile, status: :pending)
      flash[:alert] = "No pending request"
      return redirect_to(dashboard_marriage_profile_path(current_active_profile))
    end

    current_active_profile.decline_request(@marriage_profile)
    KobulEvent.record!(:declined, @marriage_profile, current_active_profile)
    ProfilePass.record!(current_active_profile, @marriage_profile)
    # A declined Kobul counts as used: the sender's held butterflies are not returned
    # (they come back only if the sender cancels or the Kobul expires unanswered)
    @marriage_profile.use_with_blocked_butterflies if @marriage_profile.respond_to?(:use_with_blocked_butterflies)
    @marriage_profile.user.notifications.create(
      content: "Sorry, #{current_active_profile.unique_id} did not accept your Kobul! Do not give up — keep exploring!",
      notifiable: @marriage_profile,
      will_email: false,
      will_sms: false
    )

    KobulOneMailer.with(user: @marriage_profile.user, profile: current_active_profile).get_rejection.deliver_later
    SmsService.call(
      @marriage_profile.user.phone_number.to_s,
      "Your Kobul was not accepted this time. Do not give up - keep exploring bolokobul.com",
      kind: :kobul1_declined
    )
    
    flash[:notice] = "Kobul rejected"
    redirect_to dashboard_marriage_profile_path(current_active_profile)
  end

  def cancel_request
    # Only the sender can cancel, and only while the Kobul is still waiting. Without this
    # check the address could be called again and again to get free butterflies back.
    unless Friendship.exists?(friendable: current_active_profile, friend: @marriage_profile, status: :pending)
      flash[:alert] = "No pending request"
      return redirect_back(fallback_location: dashboard_marriage_profile_path(current_active_profile))
    end

    current_active_profile.decline_request(@marriage_profile)
    current_active_profile.unblock_blocked_butterflies
    KobulEvent.record!(:cancelled, current_active_profile, @marriage_profile)

    current_active_profile.user.notifications.create(
      content: "You have canceled your Kobul request to #{@marriage_profile.unique_id}. Your butterfly is on its way back!",
      notifiable: @marriage_profile,
      will_email: false,
      will_sms: false 
    )
   
    flash[:notice] = "Kobul canceled, but you got your butterfly back!"
    redirect_back(fallback_location: dashboard_marriage_profile_path(current_active_profile, butterfly: "bk_animate"))
  end

  def block_profile
    current_active_profile.block_profile!(@marriage_profile)
    respond_to do |format|
      format.html do
        flash[:notice] = "Blocked successfully. You won't see each other any more."
        redirect_back fallback_location: user_homepage(current_user)
      end
      format.json { head :no_content }
    end
  end

  def unblock_profile
    if current_active_profile.unblock_profile!(@marriage_profile)
      flash[:notice] = "Unblocked Successfully"
    else
      flash[:warning] = "Only the member who blocked this profile can unblock it"
    end
    redirect_back fallback_location: root_path
  end

  # "Not interested" on a recommendation: never show this profile again
  def hide_profile
    ProfileHide.hide!(current_active_profile, @marriage_profile)
    Rails.cache.delete(RecommendationService.cache_key(current_active_profile))
    respond_to do |format|
      format.html do
        flash[:notice] = I18n.t('hidden.done', id: @marriage_profile.unique_id)
        redirect_back fallback_location: user_homepage(current_user)
      end
      format.json { head :no_content }
    end
  end

  def unhide_profile
    ProfileHide.where(marriage_profile_id: current_active_profile.id, hidden_profile_id: @marriage_profile.id).delete_all
    Rails.cache.delete(RecommendationService.cache_key(current_active_profile))
    respond_to do |format|
      format.html do
        flash[:notice] = I18n.t('hidden.shown_again', id: @marriage_profile.unique_id)
        redirect_back fallback_location: blocked_profiles_marriage_profiles_path
      end
      format.json { head :no_content }
    end
  end

  def pending_profiles
    @pending_profiles = current_active_profile.pending_friends
  end


  def blocked_profiles
    @blocked_profiles = current_active_profile.profiles_i_blocked
    @hidden_profiles = MarriageProfile.where(id: ProfileHide.where(marriage_profile_id: current_active_profile.id).order(created_at: :desc).select(:hidden_profile_id))
  end

  def refferel_code
  end

  private

  # Match % on each search result (only the profiles on the page being shown)
  def add_match_percentages(matches)
    return unless current_active_profile

    matches.each { |match| match.calculate_matching_percentage!(current_active_profile) }
  rescue StandardError => e
    Rails.logger.warn("[Search] match % failed: #{e.class}: #{e.message}")
  end

  # The profile just created in this session that has not got its preferences yet
  def pending_profile
    return if session[:marriage_profile_id].blank?

    @pending_profile ||= current_user.marriage_profiles.find_by(id: session[:marriage_profile_id])
    @pending_profile if @pending_profile && @pending_profile.partner_preference.nil? && @pending_profile.created_at > 1.day.ago
  end

  def profile_awaiting_preferences
    profile = pending_profile
    return unless profile

    # Only the same person again (same NID or passport), never a different profile
    submitted = params.dig(:marriage_profile, :nid_or_passport).to_s.strip
    profile if submitted.present? && submitted.casecmp?(profile.nid_or_passport.to_s.strip)
  end

  # Editing, switching to or viewing the dashboard of a profile is only allowed for its owner
  def require_own_profile
    return if current_user.marriage_profiles.exists?(@marriage_profile.id)

    # Opening the dashboard or search page of a profile that belongs to another account
    # (e.g. a page left open from before switching accounts): go to your own homepage
    # instead of showing a "not found" page.
    if %w[dashboard search_page].include?(action_name) && request.get? && request.format.html?
      return redirect_to(user_homepage(current_user))
    end

    raise ActiveRecord::RecordNotFound
  end

  def set_marriage_profile
    @marriage_profile = MarriageProfile.friendly.find(params[:id])
  end

  BIODATA_EXTRAS = %w[profession education father mother siblings weight about].freeze

  # Details read from an uploaded biodata (Basics step) that have no box on the Basics form:
  # kept on the profile for the later steps
  def keep_biodata_details(profile)
    raw = params.dig(:marriage_profile, :biodata_data).to_s
    return if raw.blank?

    extras = (JSON.parse(raw) rescue {})
    extras = extras.is_a?(Hash) ? extras.slice(*BIODATA_EXTRAS).transform_values { |v| v.to_s.first(1000) } : {}
    profile.biodata_data = (profile.biodata_data || {}).merge('extras' => extras, 'read_at' => Time.current.iso8601)
  end

  # Once, after the profile is saved: About me and education go straight into the profile
  # (the member can edit them); the rest is offered on the dashboard
  def fill_from_biodata(profile)
    data = profile.biodata_data || {}
    extras = data['extras'] || {}
    return if extras.blank? || data['applied']

    if profile.about_my_self.blank? && extras['about'].present?
      # Phone numbers, emails and links from the biodata are left out (not allowed in About me)
      about = MarriageProfile.without_contact_details(extras['about'])
      profile.update(about_my_self: about) if about.present?
    end
    if extras['education'].present? && profile.academic_informations.none?
      profile.academic_informations.create(degree: extras['education'].first(250))
    end
    profile.update_column(:biodata_data, data.merge('applied' => true))
  rescue StandardError => e
    Rails.logger.error "[biodata] fill failed for profile #{profile.id}: #{e.message}"
  end

  # Answers from the step-by-step registration (gender, religion, where they live), already
  # checked when they were kept
  def apply_signup_answers(profile)
    pre = session[:signup_prefill]
    return unless pre.is_a?(Hash)

    profile.gender ||= pre['gender'] if pre['gender'].present?
    profile.religion ||= pre['religion'] if pre['religion'].present?
    profile.present_location ||= pre['present_location'] if pre['present_location'].present?
  rescue ArgumentError
    nil
  end

  def marriage_profile_params
    params.require(:marriage_profile).permit(:name, :identification_document, :identification_document_cache, :biodata_document_cache, :nid_or_passport, :gender,
                                             :date_of_birth, :religion, :hometown, :present_location, :present_address,
                                             :height_ft, :height_inch, :highest_education_level, :family_type, :blood_group,
                                             :photo_1, :photo_2, :photo_3, :family_values, :marital_status, :family_status, :lives_with_family,
                                             :profile_image, :about_my_self, :special_circumstances, :description, :other_religion, :other_education, :other_gender, :hometown_country, :hometown_city, :present_location_country, :present_location_city,
                                             cultural_value_attributes: [:id, :willing_to_relocate])
  end

  def profile_dashboard_url(profile)
    "#{request.protocol + request.host_with_port}/marriage_profiles/#{profile.unique_id}/dashboard"
  end
end

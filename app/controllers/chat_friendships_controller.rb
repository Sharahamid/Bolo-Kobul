# Chat connections. There is no 2nd Kobul any more: accepting a Kobul opens the chat for
# both members. The old 2nd Kobul addresses (links in older emails, notifications and the app)
# now simply open the chat when the two members have an accepted Kobul, at no cost.
class ChatFriendshipsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_marriage_profile, except: [:pending_chat_profiles]

  # Old "Send 2nd Kobul" / "Accept 2nd Kobul": open the chat
  def send_request
    open_chat
  end

  def accept_request
    open_chat
  end

  # Ends the connection with this member: the chat and the accepted Kobul are removed and
  # they are not recommended again. Nothing is charged or returned.
  def reject_request
    me = current_active_profile
    me.decline_chat_request(@marriage_profile)
    ProfilePass.record!(me, @marriage_profile)
    Friendship.where('(friendable_id = ? AND friend_id = ?) OR (friendable_id = ? AND friend_id = ?)',
                     me.id, @marriage_profile.id, @marriage_profile.id, me.id).destroy_all
    flash[:notice] = "Connection with #{@marriage_profile.unique_id} removed."
    redirect_to dashboard_marriage_profile_path(me)
  end

  # Old "chat requests" page
  def pending_chat_profiles
    redirect_to messages_path
  end

  private

  def open_chat
    me = current_active_profile
    if me && me.kobul_connected_with?(@marriage_profile)
      me.open_chat_with!(@marriage_profile)
      redirect_to profile_message_path(@marriage_profile)
    else
      flash[:notice] = 'Send a Kobul first. When it is accepted, you can chat straight away.'
      redirect_back(fallback_location: profile_info_marriage_profile_path(@marriage_profile))
    end
  end

  def set_marriage_profile
    @marriage_profile = MarriageProfile.friendly.find(params[:id])
  end
end

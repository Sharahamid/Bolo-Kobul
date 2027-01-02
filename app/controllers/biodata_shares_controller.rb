# Opens a shared mini biodata (see MiniBiodata). No login needed: the link itself is the
# permission, and it stops working after BiodataLink::VALID_FOR.
class BiodataSharesController < ApplicationController
  def show
    profile, sharer, = BiodataLink.resolve(params[:token])
    response.headers['X-Robots-Tag'] = 'noindex, nofollow'
    return render(:expired, status: :gone, layout: false) if profile.nil? || blocked?(profile, sharer)

    pdf = Rails.cache.fetch(['mini-biodata', params[:token], profile.updated_at.to_i, Date.current], expires_in: 6.hours) do
      MiniBiodata.new(profile, sharer).to_pdf
    end
    Rails.logger.info("[biodata] #{profile.unique_id} shared by #{sharer.unique_id} opened")
    send_data pdf, type: 'application/pdf', disposition: 'inline',
                   filename: "Bolo-Kobul-biodata-#{profile.unique_id}.pdf"
  rescue MiniBiodata::Error => e
    Rails.logger.error("[biodata] #{e.message}")
    render :expired, status: :service_unavailable, layout: false
  end

  private

  # If either has blocked the other, the link doesn't open
  def blocked?(profile, sharer)
    return false if profile.id == sharer.id

    Friendship.where(friendable_id: [profile.id, sharer.id], friend_id: [profile.id, sharer.id], status: 3).exists?
  rescue StandardError
    false
  end
end

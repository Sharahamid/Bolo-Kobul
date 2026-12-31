namespace :butterfly do
  desc 'Kobuls expire after the days set in admin (Butterfly prices; 15 by default); the butterflies are returned'
  task :return_after_7_days => :environment do
    #
    # Check Kobul-1 expirations
    #
    expired_friendships = HasFriendship::Friendship.pending.where('created_at <= ?', ButterflyConfig.kobul1_expiry_days.days.ago)
    expired_friendships.each do |friendship|
      marriage_profile = friendship.friendable
      marriage_profile.unblock_blocked_butterflies
      KobulEvent.record!(:expired, marriage_profile, friendship.friend)
      marriage_profile.user.notifications.create(
        content: "Your Kobul expired without a response. Keep exploring — your soulmate is waiting!",
        notifiable: marriage_profile,
        will_email: false,
        will_sms: false
      )
      KobulOneMailer.with(sender_profile: marriage_profile, friend: friendship.friend).request_expired.deliver_later
      SmsService.call(
        marriage_profile.user.phone_number.to_s,
        "Your Kobul expired without a response. Keep going - your perfect match is out there! bolokobul.com",
        kind: :kobul1_expired
      )
      puts "MarriageProfile-#{friendship.friendable_id} Kobul-1 request expired for MarriageProfile-#{friendship.friend_id}"
      friendship.destroy
    end
    # 2nd Kobuls do not expire: they stay pending until the sender cancels or the
    # other member rejects them.
  end

  desc 'Reminder to the receiver 2 days before an unanswered Kobul expires'
  task expiry_reminders: :environment do
    # Runs once a day; each Kobul falls in this 24-hour window exactly once.
    # It expires at the first nightly run after it is N days old (N set in admin).
    days = ButterflyConfig.kobul1_expiry_days
    before = ButterflyConfig::REMINDER_DAYS_BEFORE
    if days <= before
      puts "Kobuls expire after #{days} day(s): too short for a #{before}-day reminder, none sent"
      next
    end
    helpers = Rails.application.routes.url_helpers
    sent = 0
    HasFriendship::Friendship.pending.where(created_at: (days - before + 1).days.ago..(days - before).days.ago).find_each do |friendship|
      sender = friendship.friendable
      receiver_user = friendship.friend&.user
      next if sender.nil? || receiver_user.nil? || receiver_user.deactivated

      begin
        # Web notification; the phone/app notification goes out with it automatically
        receiver_user.notifications.create(
          content: "Reminder: a Kobul you received expires in 2 days. Accept or decline it before it closes. <a href='#{helpers.profile_info_marriage_profile_path(sender)}' style='color:#FFB627;font-weight:600;'>See Who</a>",
          notifiable: friendship.friend,
          will_email: false,
          will_sms: false
        )
        KobulOneMailer.with(user: receiver_user, profile: sender).expiry_reminder.deliver_later
        sent += 1
      rescue StandardError => e
        Rails.logger.error "[kobul reminder] #{friendship.id}: #{e.message}"
      end
    end
    puts "Kobul expiry reminders sent: #{sent}"
  end

  # Runs once a day. Each Kobul falls in the 24-hour window "3 to 4 days ago" exactly once,
  # so every member gets at most one reminder per Kobul.
  KOBUL_NUDGE_DAYS = 3

  # There is no 2nd Kobul any more (an accepted Kobul opens the chat). These two names stay
  # so an older server timetable that still lists them runs without errors.
  desc 'No longer used: there is no 2nd Kobul'
  task kobul2_reminders: :environment do
    puts 'There is no 2nd Kobul any more: nothing to send'
  end

  desc 'No longer used: there is no 2nd Kobul'
  task kobul2_nudges: :environment do
    puts 'There is no 2nd Kobul any more: nothing to send'
  end

  desc "Clean up old notifications"
  task clean_notifications: :environment do
    # Each member always keeps their newest 30, however old, so the notifications
    # page can show at least 30
    ranked = Notification.select('id, ROW_NUMBER() OVER (PARTITION BY recipient_id ORDER BY created_at DESC) AS rn')
    keep_ids = Notification.unscoped.from(ranked, :ranked).where('rn <= 30').select('ranked.id')
    old = Notification.where.not(id: keep_ids)
    deleted = old.where('is_read = true AND created_at < ?', 1.month.ago).delete_all
    deleted += old.where('is_read = false AND created_at < ?', 3.months.ago).delete_all
    puts "Deleted #{deleted} old notifications"
  end

  desc "Remind users with incomplete profiles"
  # Runs weekly, but each profile gets at most one reminder every two weeks and three in
  # all. Each reminder names one section that is still missing (a different one each time
  # when more than one is missing) and links straight to it.
  task profile_incomplete_reminder: :environment do
    sent = 0
    MarriageProfile.where('completeness_reminders_sent < ?', MarriageProfile::COMPLETENESS_REMINDER_LIMIT)
                   .where('completeness_reminded_at IS NULL OR completeness_reminded_at < ?', MarriageProfile::COMPLETENESS_REMINDER_GAP.ago)
                   .find_each do |profile|
      next if profile.user.nil?
      next if profile.profile_completeness.to_i >= 80

      content = profile.completeness_reminder_text
      next if content.nil?

      profile.user.notifications.create(content: content, notifiable: profile, will_email: false, will_sms: false)
      profile.update_columns(completeness_reminders_sent: profile.completeness_reminders_sent + 1,
                             completeness_reminded_at: Time.current)
      sent += 1
    end
    puts "Profile reminders sent: #{sent}"
  end

  desc "Send weekly profile view summary to each user"
  task weekly_profile_view_summary: :environment do
    MarriageProfile.all.each do |profile|
      next if profile.user.nil?
      key = "profile_views_#{profile.id}"
      view_count = Rails.cache.read(key) || 0
      Rails.cache.delete(key)
      next if view_count == 0
      profile.user.notifications.create(
        content: "Your profile was viewed #{view_count} #{view_count == 1 ? 'time' : 'times'} this week! A complete profile attracts more attention. <a href='/marriage_profiles/#{profile.slug}/profile_info' style='color:#FFB627;font-weight:600;'>Complete Profile</a>",
        notifiable: profile,
        will_email: false,
        will_sms: false
      )
    end
    puts "Weekly profile view summaries"
  end
end

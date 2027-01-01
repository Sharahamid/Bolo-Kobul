# Previews of the member emails (development only): open /rails/mailers to see them.
# They use the first members in the database, so run them where test data exists.
class MemberEmailsPreview < ActionMailer::Preview
  def kobul_sent
    KobulOneMailer.with(user: sender.user, profile: receiver).send_request
  end

  def kobul_received
    KobulOneMailer.with(user: receiver.user, profile: sender).receive_request
  end

  def kobul_accepted
    KobulOneMailer.with(user: sender.user, profile: receiver).get_acceptance
  end

  def kobul_declined
    KobulOneMailer.with(user: sender.user, profile: receiver).get_rejection
  end

  def kobul_expiry_reminder
    KobulOneMailer.with(user: receiver.user, profile: sender).expiry_reminder
  end

  def welcome
    UserAccountMailer.with(user: sender.user).registration
  end

  def butterflies_low
    UserAccountMailer.with(user: sender.user, count: 2).butterflies_low
  end

  def chat_message
    ChatMessageMailer.with(user: receiver.user, sender_profile: sender, chat_url: 'https://bolokobul.com/messages').new_message
  end

  private

  def sender
    MarriageProfile.order(:id).first
  end

  def receiver
    MarriageProfile.order(:id).second || sender
  end
end

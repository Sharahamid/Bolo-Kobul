# == Schema Information
#
# Table name: users
#
#  id                      :bigint           not null, primary key
#  advanced_search         :integer          default("disabled")
#  block_butterfly_number  :integer
#  butterfly_number        :integer
#  confirmation_sent_at    :datetime
#  confirmation_token      :string
#  confirmed_at            :datetime
#  country_code            :string           default(""), not null
#  created_for             :integer
#  current_sign_in_at      :datetime
#  current_sign_in_ip      :inet
#  deactivated             :boolean          default(FALSE)
#  email                   :string           default(""), not null
#  encrypted_password      :string           default(""), not null
#  failed_attempts         :integer          default(0), not null
#  identification_document :string
#  is_reference            :boolean          default(FALSE)
#  last_sign_in_at         :datetime
#  last_sign_in_ip         :inet
#  locked_at               :datetime
#  name                    :string           default(""), not null
#  otp                     :string
#  phone_number            :string           default(""), not null
#  provider                :string
#  refferel_code           :string
#  refferel_promo_code     :string
#  remember_created_at     :datetime
#  reset_password_sent_at  :datetime
#  reset_password_token    :string
#  sign_in_count           :integer          default(0), not null
#  slug                    :string
#  text_alert              :integer          default("off")
#  uid                     :string
#  unconfirmed_email       :string
#  unlock_token            :string
#  username                :string
#  verified                :boolean          default(FALSE), not null
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  authy_id                :integer
#  national_id             :string           default(""), not null
#
# Indexes
#
#  index_users_on_confirmation_token    (confirmation_token) UNIQUE
#  index_users_on_reset_password_token  (reset_password_token) UNIQUE
#  index_users_on_slug                  (slug) UNIQUE
#  index_users_on_unlock_token          (unlock_token) UNIQUE
#  index_users_on_username              (username) UNIQUE
#

#TODO: should have user type field
class User < ApplicationRecord
  # Admin filter "Profile ID" (see ProfileIdFilter)
  include ProfileIdFilter
  def self.rows_for_profile_id(text)
    where(id: ProfileIdFilter.user_ids_from(text))
  end

  #
  # enum, constant & attr
  include UserConcern
  # validate: true - an unknown value (e.g. a bot typing the label "Created For*") shows a
  # normal form error instead of crashing the sign-up page
  enum :created_for, %i[self parents sibling relative friend colleague children other_as_matchmaker], validate: true
  enum :text_alert, %i[off on]
  enum :advanced_search, %i[disabled enabled]

  attr_writer :login
  extend FriendlyId
  friendly_id :name, use: :slugged

  # Names in non-Latin scripts (e.g. Bangla) produce an empty slug; fall back to a random one
  def normalize_friendly_id(value)
    super.presence || "user-#{SecureRandom.alphanumeric(8).downcase}"
  end

  #
  # Devise configuration
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :omniauthable, :validatable, omniauth_providers: %i[facebook google_oauth2], authentication_keys: [:login]

  # A member who signs up on the Bangla site gets Bangla emails from the start
  before_create { self.locale ||= 'bn' if I18n.locale.to_s == 'bn' }

  # Devise emails (password reset) in the member's chosen language
  def send_devise_notification(notification, *args)
    language = I18n.available_locales.map(&:to_s).include?(locale.to_s) ? locale : I18n.default_locale
    I18n.with_locale(language) { super }
  end

  # TODO: need to add all the remaining associations
  #
  # Associations
  #

  has_many :marriage_profiles, dependent: :destroy

  # The profile to open after signing in: the oldest one that has finished setup
  # (has partner preferences), otherwise the oldest one. Without an order the
  # database may return any profile, so members with a second, unfinished
  # profile were sometimes sent to an empty Preference page.
  def main_marriage_profile
    marriage_profiles.left_joins(:partner_preference)
                     .order(Arel.sql('CASE WHEN partner_preferences.id IS NULL THEN 1 ELSE 0 END'), :id)
                     .first
  end
  has_many :customer_supports, dependent: :destroy
  has_one :advertiser_profile, dependent: :destroy
  has_many :notifications, foreign_key: 'recipient_id', dependent: :destroy
  has_many :push_subscriptions, dependent: :destroy
  has_many :orders
  #
  # validations
  #

  # From Devise module Validatable
  validates_presence_of :created_for, :name, :email, :phone_number

  # Registering for someone else (parent, sibling, matchmaker...): the sign-up forms ask
  # them to confirm the candidate's permission, true details and age 18+. Checked only on
  # those forms (consent_required is set by the sign-up controllers).
  attr_accessor :candidate_consent, :consent_required
  validate :candidate_consent_given, on: :create, if: :consent_required
  before_create :stamp_candidate_consent

  def for_someone_else?
    created_for.present? && created_for.to_s != 'self'
  end
  validate :name_not_spam

  def name_not_spam
    if name.present? && name.match?(/\A[A-Z]{8,}\z/)
      Rails.logger.warn("[BOT BLOCKED - Name Filter] #{Time.current} | Name: #{name} | Email: #{email}")
      BlockedRegistrationAttempt.create(name: name, email: email, phone: phone_number, attempt_type: "name_filter", ip_address: nil)
      errors.add(:name, "is invalid")
    end
  end

  # Letters in any script (e.g. Bangla) plus common name punctuation: - . ' ( ) ,
  validates :name, length: { minimum: 2, maximum: 50 },
                   format: { with: /\A[\p{L}\p{M}\s\-\.'(),]+\z/u, message: 'can only have letters and spaces (no numbers or symbols like @ or #)' }
  validate :name_looks_real

  def name_looks_real
    return if name.blank?
    # Single-word English names must have a reasonable vowel ratio (catches bot strings
    # like "xKqzPwt"); multi-word names are skipped so abbreviations like "Md Shfqt" pass
    vowels = name.count('aeiouAEIOU').to_f
    letters = name.count('a-zA-Z').to_f
    if letters > 4 && !name.strip.include?(' ') && (vowels / letters) < 0.15
      errors.add(:name, 'does not appear to be a real name')
      return
    end
    # Random letters have almost no vowels ("Ywdlbvm Yydzr", "Atxhzm Yybnzlx"); real names,
    # even with short forms like "Md", have far more. A y counts as a vowel except at the
    # start of a word, so "Rhythm Khan" is fine.
    english = name.scan(/[a-zA-Z]+/)
    letters = english.sum(&:length)
    if letters >= 10 && (new_record? || will_save_change_to_name?)
      vowels = english.sum { |word| word[0].to_s.count('aeiouAEIOU') + word[1..].to_s.count('aeiouyAEIOUY') }
      if vowels.to_f / letters < 0.16
        errors.add(:name, 'does not appear to be a real name')
        return
      end
    end
    # No random mixed case (e.g. sUlIYyFQLU) - check for 3+ alternating cases
    if name.match?(/[a-z][A-Z][a-z][A-Z][a-z][A-Z]/) || name.match?(/[A-Z][a-z][A-Z][a-z][A-Z][a-z]/)
      errors.add(:name, 'does not appear to be a real name')
      return
    end
    # Name should have at least one space for full name, or be a short single name
    if name.length > 20 && !name.include?(' ')
      errors.add(:name, 'please enter your full name')
    end
  end
  validates_uniqueness_of :email
  validate :phone_number_not_taken
  before_validation { self.phone_number = PhoneNumber.normalize(phone_number) if phone_number_changed? && phone_number.present? }
  validate :phone_number_not_spam

  # One account per phone number, however it was typed (017…, +880 17…, 8801 7…)
  def phone_number_not_taken
    return if phone_number.blank?
    return unless PhoneNumber.matching(User.where.not(id: id), phone_number).exists?

    errors.add(:phone_number, :taken)
  end

  def phone_number_not_spam
    return unless phone_number.present?
    digits = phone_number.to_s.gsub(/[^0-9]/, '')
    # Numbers outside Bangladesh need their country code (+1, +44 …): codes for them go by
    # email, and bots send bare 10-digit numbers like 9803722736
    if (new_record? || will_save_change_to_phone_number?) &&
       !(PhoneNumber.bd_local(phone_number) || phone_number.to_s.strip.start_with?('+', '00'))
      errors.add(:phone_number, 'must be a Bangladeshi mobile number (01…), or start with + and the country code')
      return
    end
    # Bangladesh chosen in the country list, but not a Bangladeshi mobile number
    if (new_record? || will_save_change_to_phone_number?) &&
       PhoneNumber.clean(phone_number).start_with?('+880') && !PhoneNumber.bd_local(phone_number)
      errors.add(:phone_number, "doesn't look right. Please enter 11 digits starting with 01 (for example 01712345678)")
      return
    end
    # Must have between 7 and 15 digits
    if digits.length < 7 || digits.length > 15
      errors.add(:phone_number, "is invalid")
      return
    end
    # Block obviously fake numbers (all same digit like 1111111111)
    if digits.chars.uniq.length == 1
      errors.add(:phone_number, "is invalid")
      return
    end
    # Block sequential numbers like 1234567890
    if digits == digits.chars.each_cons(2).all? { |a, b| b.to_i == a.to_i + 1 }.to_s
      errors.add(:phone_number, "is invalid")
    end
  end
  validates_uniqueness_of :refferel_promo_code,
                          unless: -> { refferel_promo_code.nil? }
  validate :password_regex

  #
  # callbacks
  #

  before_create :generate_refferel_code, :set_otp
  before_save :downcase_email
  after_create :give_default_butterfly

  #
  # instance methods
  #

  def earn_bf_by_reference(referral_promo_code)
    referred_by_user = User.where.not(id: self.id).find_by(refferel_code: referral_promo_code)
    referred_to_user = User.find_by(refferel_promo_code: referral_promo_code)
    if referred_by_user.present? && !referred_to_user.present?
      self.refferel_promo_code = referral_promo_code
      if self.save
        self.give_bf_to_referral(referred_by_user)
        return "Promo code updated successfully"
      else
        return "#{self.errors.full_messages.first}"
      end
    elsif referred_by_user.present? && !referred_by_user.is_reference.present? && referred_to_user.present?
      self.give_bf_to_referral(referred_by_user)
    else
      return "Promo code invalid. Please try another"
    end
  end

  def give_bf_to_referral(referred_by_user)
    if self.marriage_profiles.present? && self.marriage_profiles.pluck(:profile_completeness).include?(100)
      referred_by_user.update(butterfly_number: referred_by_user.butterfly_number + 1)
      referred_by_user.notifications.create(
        content: "You have received a butterfly from #{self.name} through a referral!",
        notifiable: self,
        will_email: false # its own email below, instead of the general "new update" one
      )
      UserAccountMailer.with(user: referred_by_user, friend_name: self.name).referral_reward.deliver_later if referred_by_user.email.present?
    end
  end

  # First notification in the bell after the account is verified
  def welcome_notification!
    notifications.create(
      content: "Welcome to Bolo Kobul! Your account is ready. Complete your profile and partner preferences to see your best matches. <a href='/' style='color:#FFB627;font-weight:600;'>Get Started →</a>",
      notifiable: self,
      will_email: false,
      will_sms: false
    )
  rescue StandardError => e
    Rails.logger.warn("[welcome] notification failed for user #{id}: #{e.message}")
  end

  def login
    @login || self.phone_number || self.email
  end

  def generate_refferel_code
    self.refferel_code = SecureRandom.hex(2)
  end
  #
  # Class Methods
  #

  def self.deactivated_users_profile_ids
    deactivated_users_profile_ids = User.where(deactivated:true)&.map{|u| u.marriage_profiles}.flatten.compact.map(&:id)
      # deactivated_users_profiles = deactivated_users_profile_ids.present? ? MarriageProfile.where.not(id: deactivated_users_profile_ids) : []
  end

  def self.from_omniauth(auth)
    where(provider: auth.provider, uid: auth.uid).first_or_create do |user|
      # Random password for Google / Facebook sign-ups, meeting the password rules
      user.password = "#{Devise.friendly_token[0, 20]}Aa1!"
      user.name = auth.info.name
      #user.image = auth.info.image # assuming the user model has an image
      # user.skip_confirmation!
    end
  end

  def self.new_with_session(params, session)
    super.tap do |user|
      if data = session["devise.facebook_data"] && session["devise.facebook_data"]["extra"]["raw_info"]
        user.email = data["email"] if user.email.blank?
      end
    end
  end

  def self.find_first_by_auth_conditions(warden_conditions)
    conditions = warden_conditions.dup
    if login = conditions.delete(:login)
      by_email = where(conditions).where(['lower(email) = ?', login.downcase]).first
      by_email || PhoneNumber.matching(where(conditions), login).first
    else
      if conditions[:phone_number].nil?
        where(conditions).first
      else
        PhoneNumber.matching(where(conditions.except(:phone_number)), conditions[:phone_number]).first
      end
    end
  end

  # Account deletion: the member asks, the account is hidden at once and erased for good
  # after DELETION_GRACE_PERIOD (AccountDeletionService, run nightly). Logging in before
  # then lets them cancel.
  DELETION_GRACE_PERIOD = 30.days

  scope :due_for_deletion, -> { where('deletion_requested_at <= ?', DELETION_GRACE_PERIOD.ago) }

  def deletion_scheduled?
    deletion_requested_at.present?
  end

  def deletion_date
    deletion_requested_at && (deletion_requested_at + DELETION_GRACE_PERIOD).to_date
  end

  def request_deletion!
    update_columns(deactivated: true, deletion_requested_at: Time.current)
  end

  def cancel_deletion!
    update_columns(deactivated: false, deletion_requested_at: nil)
  end

  # Website: stay signed in for 3 days. Installed app (Current.remember_in_app is set at
  # sign-in): until the member signs out.
  def remember_expires_at
    Current.remember_in_app ? super : 3.days.from_now
  end

  def active_for_authentication?
    verified?
  end

  # BK+ membership is active
  # Message from the team (Admin > Users > Edit): where its button takes the member
  ADMIN_MESSAGE_ACTIONS = {
    '' => 'Just "OK, got it"',
    'photos' => 'Button: Update my photos',
    'profile' => 'Button: Complete my profile',
    'verify' => 'Button: Get verified',
    'support' => 'Button: Contact support'
  }.freeze

  before_save :stamp_admin_message

  # A message waiting to be shown in the pop-up
  def admin_message_waiting?
    admin_message.present? && admin_message_sent_at.present? &&
      (admin_message_seen_at.nil? || admin_message_seen_at < admin_message_sent_at)
  end

  def bk_plus?
    bk_plus_until.present? && bk_plus_until > Time.current
  end

  # Codes quietly keep working for 3 days, though members are told 10 minutes
  OTP_VALID_FOR = 3.days
  OTP_MAX_ATTEMPTS = 5

  def self.generate_otp
    SecureRandom.random_number(1_000_000).to_s.rjust(6, '0')
  end

  # Checks a verification code: it must match, be under 3 days old, and at most
  # 5 guesses are allowed per code. Returns :ok, :wrong, :expired or :too_many_attempts.
  def check_otp(code)
    return :expired if otp.blank? || otp_sent_at.nil? || otp_sent_at < OTP_VALID_FOR.ago

    # Count the guess in the database first (atomic, so parallel guesses all count)
    User.update_counters(id, otp_attempts: 1)
    return :too_many_attempts if User.where(id: id).pick(:otp_attempts).to_i > OTP_MAX_ATTEMPTS

    ActiveSupport::SecurityUtils.secure_compare(otp.to_s, code.to_s.strip) ? :ok : :wrong
  end

  # A code can only be used once
  def clear_otp!
    update_columns(otp: nil, otp_sent_at: nil, otp_attempts: 0)
  end

  # Allows a new code at most once a minute (each one costs an SMS)
  def otp_resend_allowed?
    otp_sent_at.nil? || otp_sent_at < 1.minute.ago
  end

  # Sends a new verification code (SMS for Bangladeshi numbers, email for other
  # countries). Returns true when it was sent.
  def send_otp
    update_columns(otp: User.generate_otp, otp_sent_at: Time.current, otp_attempts: 0)
    message = "Welcome to Bolo Kobul! Your verification code is #{otp}. Valid for 10 minutes. Not you? Please contact support@bolokobul.com\n\n@bolokobul.com ##{otp}"
    # Only Bangladeshi mobile numbers can get a text; any other number (with or without
    # a + and country code) gets the code by email
    @otp_sent_by = nil
    if PhoneNumber.bd_local(phone_number)
      if SmsService.call(phone_number.to_s, message, kind: :otp).present?
        @otp_sent_by = :sms
        return true
      end

      # The text could not be sent (e.g. SMS balance used up): email the code instead
      email_otp
    else
      email_otp
    end
  end

  # :sms or :email after #send_otp, so the page can say where to look
  attr_reader :otp_sent_by

  def email_otp
    return false if email.blank? || email.to_s.end_with?('@bolokobul.local')

    UserAccountMailer.with(user: self).otp_verification.deliver_now
    @otp_sent_by = :email
    true
  rescue => e
    Rails.logger.error "OTP email failed for #{email}: #{e.message}"
    false
  end

  private

  def password_regex
    # 8+ characters with an uppercase letter, a lowercase letter, a number and a symbol.
    # Applies to new passwords only (sign-up, change, reset); existing passwords keep working.
    return if password.blank? || password =~ /\A(?=.*[A-Z])(?=.*[a-z])(?=.*\d)(?=.*[^A-Za-z0-9\s]).{8,}\z/
    errors.add :password, I18n.t('pwd_rules.error')
  end

  def give_default_butterfly
    if created_for == "self"
      self.update(
        butterfly_number: ButterflyConfig.last&.num_of_free_butterfly || 0
      )
    end
  end

  def set_otp
    self.otp = User.generate_otp
  end

  def downcase_email
    self.email = email.downcase if email.present?
  end

  private

  # A new or changed message counts as unread again
  def stamp_admin_message
    return unless will_save_change_to_admin_message? || will_save_change_to_admin_message_action?

    if admin_message.present?
      self.admin_message_sent_at = Time.current
      self.admin_message_seen_at = nil
    else
      self.admin_message_sent_at = nil
    end
  end

  def candidate_consent_given
    return unless for_someone_else?
    return if candidate_consent.to_s == '1'

    errors.add(:candidate_consent, I18n.t('signup.candidate_consent_needed'))
  end

  def stamp_candidate_consent
    self.candidate_consent_at = Time.current if for_someone_else? && candidate_consent.to_s == '1'
  end
end

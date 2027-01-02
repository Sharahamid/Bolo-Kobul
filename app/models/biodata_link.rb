require 'openssl'

# The short code in a shared biodata link (/b/<code>): which profile, who shared it and
# on which day, protected by a secret signature so nobody can make or change one. Nothing
# is stored: the code itself carries the details. Links stop working after VALID_FOR (3 days).
module BiodataLink
  VALID_FOR = 3.days
  EPOCH = Date.new(2026, 1, 1)

  module_function

  def token_for(profile, sharer, day = Date.current)
    body = [profile.id, sharer.id, (day - EPOCH).to_i].map { |n| n.to_s(36) }.join('-')
    "#{body}-#{signature(body)}"
  end

  # [profile, sharer] for a valid, unexpired code; nil otherwise
  def resolve(token)
    parts = token.to_s.split('-')
    return nil unless parts.size == 4

    body = parts[0, 3].join('-')
    return nil unless ActiveSupport::SecurityUtils.secure_compare(signature(body), parts[3])

    profile_id, sharer_id, days = parts[0, 3].map { |p| Integer(p, 36) }
    shared_on = EPOCH + days
    return nil if shared_on > Date.current || shared_on < Date.current - VALID_FOR

    profile = MarriageProfile.find_by(id: profile_id)
    sharer = MarriageProfile.find_by(id: sharer_id)
    return nil if profile.nil? || sharer.nil?
    return nil if profile.user.nil? || profile.user.deactivated? || sharer.user&.deactivated?

    [profile, sharer, shared_on]
  rescue ArgumentError
    nil
  end

  def signature(body)
    key = Rails.application.key_generator.generate_key('bolo-kobul biodata link', 32)
    OpenSSL::HMAC.hexdigest('SHA256', key, body)[0, 12]
  end
end

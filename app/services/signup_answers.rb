# The answers given on the registration steps (gender, religion, where they live), checked
# before they are kept for the profile form. Used by the normal and the Google sign-up.
module SignupAnswers
  def self.clean(raw)
    raw = raw.to_unsafe_h if raw.respond_to?(:to_unsafe_h)
    raw = (raw || {}).to_h.stringify_keys
    kept = {}
    kept['gender'] = raw['gender'] if MarriageProfile.genders.key?(raw['gender'].to_s)
    kept['religion'] = raw['religion'] if MarriageProfile.religions.key?(raw['religion'].to_s)
    location = raw['present_location'].to_s
    kept['present_location'] = location if location == 'Outside Bangladesh' || (location.present? && District.exists?(name: location))
    kept
  end
end

# Matches shown to visitors before they join (home page "I'm looking for…" search).
# Only verified, active members; photos are shown blurred (made on the server, so the real
# photo never reaches the visitor) and no names or profile IDs are shown.
class PreviewMatches
  COUNT = 6
  # Kept outside the public folder and sent by the site itself (home#preview_photo):
  # the web server does not serve these files directly
  BLUR_DIR = %w[tmp preview_blur].freeze
  TOKEN = /\A[0-9a-f]{24}\z/

  def self.find(looking_for:, age_from:, age_to:, religion: nil, location: nil)
    gender = looking_for == 'groom' ? 'male' : 'female'
    today = Date.current
    base = MarriageProfile.joins(:user)
                          .where(users: { verified: true, deletion_requested_at: nil })
                          .where('users.deactivated IS NOT TRUE')
                          .where(gender: gender)
                          .where(date_of_birth: (today - (age_to + 1).years + 1.day)..(today - age_from.years))
                          .includes(:privacy_setting, :user)
    # Closest first: religion and place, then religion only, then anyone in the age range
    tries = []
    tries << base.where(religion: religion, present_location: location) if religion && location
    tries << base.where(religion: religion) if religion
    tries << base.where(present_location: location) if location && !religion
    tries << base
    found = []
    tries.each do |scope|
      break if found.size >= COUNT
      found += scope.where.not(id: found.map(&:id))
                    .order(Arel.sql('profile_image IS NULL, marriage_profiles.updated_at DESC'))
                    .limit(COUNT - found.size).to_a
    end
    found
  end

  # The blurred file for a token from blurred_photo_url, or nil
  def self.blurred_file(token)
    return nil unless token.to_s.match?(TOKEN)

    path = Rails.root.join(*BLUR_DIR, "#{token}.jpg")
    File.exist?(path) ? path : nil
  end

  # A small, heavily blurred copy of the profile photo, or nil (no photo, or it can't be read)
  def self.blurred_photo_url(profile)
    upload = profile.profile_image.presence || profile.photo_1.presence
    path = upload&.path
    return nil unless path && File.exist?(path)

    stamp = File.mtime(path).to_i
    name = Digest::SHA256.hexdigest("#{profile.id}-#{stamp}-#{Rails.application.secret_key_base}")[0, 24] + '.jpg'
    dir = Rails.root.join(*BLUR_DIR)
    out = dir.join(name)
    unless File.exist?(out)
      FileUtils.mkdir_p(dir)
      image = MiniMagick::Image.open(path)
      image.combine_options do |c|
        c.auto_orient
        c.resize '96x96^'
        c.gravity 'center'
        c.extent '96x96'
        c.blur '0x9'
        c.strip
        c.quality '60'
      end
      image.format 'jpg'
      image.write(out.to_s)
    end
    "/matches-preview/photo/#{name.delete_suffix('.jpg')}.jpg"
  rescue StandardError => e
    Rails.logger.warn("[preview blur] #{profile.id}: #{e.class}")
    nil
  end
end

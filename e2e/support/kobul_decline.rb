# Test helper for "a declined Kobul is used". LOCAL / TEST DATABASES ONLY.
#   setup : Carol sends a fresh Kobul to Bob (any old link between them is removed first)
#   state : prints Carol's butterflies as "balance held pending"
abort('Not for production') if Rails.env.production?
carol = User.find_by!(email: 'carol@example.com').marriage_profiles.first
bob = User.find_by!(email: 'bob@example.com').marriage_profiles.first
# A Kobul costs 1 butterfly during this test (the test database has no prices set);
# 'state' puts the price back the way it was.
config = ButterflyConfig.last || ButterflyConfig.create!
if ARGV.first == 'setup'
  File.write(Rails.root.join('tmp', 'e2e_kobul_price'), config.profile_view_butterflies.to_i.to_s)
  config.update_columns(profile_view_butterflies: 1) if config.profile_view_butterflies.to_i < 1
  Friendship.where(friendable_id: [carol.id, bob.id], friend_id: [carol.id, bob.id]).destroy_all
  carol.user.update_columns(butterfly_number: 20, block_butterfly_number: 0)
  carol.reload.friend_request(bob)
  carol.block_butterflies
end
if ARGV.first == 'state'
  saved = Rails.root.join('tmp', 'e2e_kobul_price')
  if File.exist?(saved)
    config.update_columns(profile_view_butterflies: File.read(saved).to_i)
    File.delete(saved)
  end
end
carol.user.reload
pending = Friendship.where(friendable_id: [carol.id, bob.id], friend_id: [carol.id, bob.id]).exists?
print "#{carol.user.butterfly_number} #{carol.user.block_butterfly_number} #{pending}"

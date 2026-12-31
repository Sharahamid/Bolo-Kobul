# Test helper for "a declined Kobul is used". LOCAL / TEST DATABASES ONLY.
#   setup : Carol sends a fresh Kobul to Bob (any old link between them is removed first)
#   state : prints Carol's butterflies as "balance held pending"
abort('Not for production') if Rails.env.production?
carol = User.find_by!(email: 'carol@example.com').marriage_profiles.first
bob = User.find_by!(email: 'bob@example.com').marriage_profiles.first
if ARGV.first == 'setup'
  Friendship.where(friendable_id: [carol.id, bob.id], friend_id: [carol.id, bob.id]).destroy_all
  carol.user.update_columns(butterfly_number: 20, block_butterfly_number: 0)
  carol.reload.friend_request(bob)
  carol.block_butterflies
end
carol.user.reload
pending = Friendship.where(friendable_id: [carol.id, bob.id], friend_id: [carol.id, bob.id]).exists?
print "#{carol.user.butterfly_number} #{carol.user.block_butterfly_number} #{pending}"

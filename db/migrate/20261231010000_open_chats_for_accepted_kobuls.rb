# There is no 2nd Kobul any more: an accepted 1st Kobul means the two members can chat.
# For members already connected:
# - every accepted Kobul gets both chat connections (accepted) and a private chat room
# - a 2nd Kobul still waiting for an answer becomes an open chat; the sender's butterflies
#   that were "In Process" for it are counted as used (the chat they paid for is now open)
class OpenChatsForAcceptedKobuls < ActiveRecord::Migration[8.1]
  class Friendship < ActiveRecord::Base; self.table_name = 'friendships'; end
  class ChatFriendship < ActiveRecord::Base; self.table_name = 'chat_friendships'; end
  class ChatRoom < ActiveRecord::Base; self.table_name = 'chat_rooms'; end
  class ChatRoomUser < ActiveRecord::Base; self.table_name = 'chat_room_users'; end
  class MarriageProfile < ActiveRecord::Base; self.table_name = 'marriage_profiles'; end
  class User < ActiveRecord::Base; self.table_name = 'users'; end
  class ButterflyConfig < ActiveRecord::Base; self.table_name = 'butterfly_configs'; end

  PENDING = 0
  ACCEPTED = 2

  def up
    chat_cost = ButterflyConfig.order(:id).last&.chat_butterflies.to_i
    now = Time.current

    # 1. 2nd Kobuls still waiting: release the sender's "In Process" butterflies as used
    ChatFriendship.where(status: PENDING).find_each do |sent|
      user_id = MarriageProfile.where(id: sent.marriage_profile_id).pick(:user_id)
      user = user_id && User.find_by(id: user_id)
      next unless user && chat_cost.positive?

      user.update_columns(block_butterfly_number: [user.block_butterfly_number.to_i - chat_cost, 0].max)
    end

    # 2. Every accepted 1st Kobul: open the chat both ways
    opened = 0
    # A Kobul is two rows (sender's and receiver's). The receiver's row is already 1 while it
    # waits; it is accepted only when every row between the two members is 1.
    pairs = Friendship.where(status: 1).pluck(:friendable_id, :friend_id).map(&:sort).uniq
    pairs.each do |a, b|
      next if a.blank? || b.blank? || a == b
      statuses = Friendship.where(friendable_id: a, friend_id: b).or(Friendship.where(friendable_id: b, friend_id: a)).pluck(:status)
      next unless statuses.any? && statuses.all? { |st| st.to_i == 1 }
      next unless MarriageProfile.where(id: [a, b]).count == 2

      [[a, b], [b, a]].each do |own, other|
        row = ChatFriendship.find_or_initialize_by(marriage_profile_id: own, chat_friend_id: other)
        next if row.persisted? && row.status == ACCEPTED

        row.status = ACCEPTED
        row.updated_at = now
        row.created_at ||= now
        row.save!
      end

      shared = ChatRoomUser.where(marriage_profile_id: a).pluck(:chat_room_id) &
               ChatRoomUser.where(marriage_profile_id: b).pluck(:chat_room_id)
      next if ChatRoom.where(id: shared, is_private: true).exists?

      room = ChatRoom.create!(is_private: true, created_at: now, updated_at: now)
      ChatRoomUser.create!(marriage_profile_id: a, chat_room_id: room.id, created_at: now, updated_at: now)
      ChatRoomUser.create!(marriage_profile_id: b, chat_room_id: room.id, created_at: now, updated_at: now)
      opened += 1
    end
    say "Chats opened for accepted Kobuls: #{opened}"
  end

  def down
    # Nothing to undo: chats that were opened stay open
  end
end

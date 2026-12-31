# A permanent record of each Kobul step (sent, accepted, declined, cancelled, expired), for
# the Admin figures. The Kobul itself is deleted when declined or cancelled, so it can't be counted.
class CreateKobulEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :kobul_events do |t|
      t.string :kind, null: false
      t.integer :sender_id
      t.integer :receiver_id
      t.datetime :created_at, null: false
    end
    add_index :kobul_events, [:kind, :created_at]
  end
end

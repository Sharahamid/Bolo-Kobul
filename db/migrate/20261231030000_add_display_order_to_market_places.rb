# Wedding Shopping listings get an order the admin can change (smaller numbers first).
# Existing listings keep their current order, except that Soubenco moves to just below
# Trip & Deal. New listings go to the end.
class AddDisplayOrderToMarketPlaces < ActiveRecord::Migration[8.1]
  def up
    add_column :market_places, :display_order, :integer, default: 1000, null: false

    rows = select_rows('SELECT id, name FROM market_places ORDER BY id')
    soubenco = rows.find { |_id, name| name.to_s =~ /soubenco/i }
    trip = rows.find { |_id, name| name.to_s =~ /trip\s*(&|&amp;|and|n)\s*deal/i }
    if soubenco && trip
      rows.delete(soubenco)
      rows.insert(rows.index(trip) + 1, soubenco)
    end
    rows.each_with_index do |(id, _name), i|
      execute("UPDATE market_places SET display_order = #{(i + 1) * 10} WHERE id = #{id.to_i}")
    end
  end

  def down
    remove_column :market_places, :display_order
  end
end

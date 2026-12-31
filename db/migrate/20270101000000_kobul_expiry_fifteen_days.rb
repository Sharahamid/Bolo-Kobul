# Kobuls now stay open for 15 days (was 7). It can still be changed in Admin > Butterfly prices.
class KobulExpiryFifteenDays < ActiveRecord::Migration[8.1]
  def up
    change_column_default :butterfly_configs, :kobul1_expiry_days, from: 7, to: 15
    execute('UPDATE butterfly_configs SET kobul1_expiry_days = 15 WHERE kobul1_expiry_days = 7')
  end

  def down
    change_column_default :butterfly_configs, :kobul1_expiry_days, from: 15, to: 7
  end
end

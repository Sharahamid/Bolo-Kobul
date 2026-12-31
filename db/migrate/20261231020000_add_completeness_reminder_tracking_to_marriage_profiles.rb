# The "complete your profile" reminder: at most one every two weeks, three in all
class AddCompletenessReminderTrackingToMarriageProfiles < ActiveRecord::Migration[8.1]
  def change
    add_column :marriage_profiles, :completeness_reminders_sent, :integer, default: 0, null: false
    add_column :marriage_profiles, :completeness_reminded_at, :datetime
  end
end

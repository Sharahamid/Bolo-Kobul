# "Does the candidate live with their family?" (Yes / No) on the profile form's Family step
class AddLivesWithFamilyToMarriageProfiles < ActiveRecord::Migration[8.1]
  def change
    add_column :marriage_profiles, :lives_with_family, :boolean
  end
end

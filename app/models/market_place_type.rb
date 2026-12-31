# == Schema Information
#
# Table name: market_place_types
#
#  id         :bigint           not null, primary key
#  name       :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#

class MarketPlaceType < ApplicationRecord
  #
  # Associations
  #
  has_many :market_places, dependent: :destroy

  #
  # Validations
  #
  validates_presence_of :name
  validates_uniqueness_of :name

  # Order of the Wedding Shopping menu (Admin > Market Place Types > Display order)
  scope :menu_order, -> { order(:display_order, :id) }

  # Only categories that have at least one live listing (empty ones are hidden
  # from the Wedding Shopping menu and the filter until a listing is approved)
  scope :with_listings, -> { where(id: MarketPlace.live.reorder(nil).select(:market_place_type_id)) }
end

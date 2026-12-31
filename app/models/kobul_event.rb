# One row per Kobul step, kept for the Admin figures (see the migration for why).
class KobulEvent < ApplicationRecord
  KINDS = %w[sent accepted declined cancelled expired].freeze
  validates :kind, inclusion: { in: KINDS }

  # Never lets a counting problem stop the Kobul step itself
  def self.record!(kind, sender, receiver)
    create!(kind: kind.to_s, sender_id: sender&.id, receiver_id: receiver&.id, created_at: Time.current)
  rescue StandardError => e
    Rails.logger.warn("[kobul_event] #{kind}: #{e.message}")
    nil
  end

  # How many of a step happened, optionally within a date range. Before this record
  # started, the count comes from the notifications that were sent at each step.
  NOTE_PATTERNS = {
    'sent' => 'Your Kobul has been sent successfully%',
    'accepted' => 'Good news! % has accepted your Kobul%',
    'declined' => 'Sorry, % did not accept your Kobul%'
  }.freeze

  def self.count_of(kind, range = nil)
    started = minimum(:created_at)
    events = where(kind: kind.to_s)
    events = events.where(created_at: range) if range
    total = events.count
    pattern = NOTE_PATTERNS[kind.to_s]
    if pattern
      notes = Notification.where('content LIKE ?', pattern)
      notes = notes.where('created_at < ?', started) if started
      notes = notes.where(created_at: range) if range
      total += notes.count
    end
    total
  rescue StandardError
    0
  end
end

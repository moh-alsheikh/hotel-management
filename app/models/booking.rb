# frozen_string_literal: true

class Booking < ApplicationRecord
  # ---------------------------------------------------------------------------
  # Associations
  # ---------------------------------------------------------------------------
  belongs_to :hotel
  belongs_to :room
  belongs_to :guest

  # ---------------------------------------------------------------------------
  # Enums
  # ---------------------------------------------------------------------------
  enum :status, {
    pending:     'pending',
    confirmed:   'confirmed',
    checked_in:  'checked_in',
    checked_out: 'checked_out',
    cancelled:   'cancelled'
  }, prefix: true

  # ---------------------------------------------------------------------------
  # Validations
  # ---------------------------------------------------------------------------
  validates :check_in,      presence: true
  validates :check_out,     presence: true
  validates :guests_count,  presence: true
  validates :status,        presence: true
  validates :room,          presence: true
  validates :guest,         presence: true
  validates :hotel,         presence: true

  validates :guests_count, numericality: { greater_than: 0 }, allow_nil: true

  validate :check_out_after_check_in
  validate :room_availability, on: :create
  validate :hotel_consistency

  # ---------------------------------------------------------------------------
  # Callbacks
  # ---------------------------------------------------------------------------
  before_create :calculate_total_price

  # ---------------------------------------------------------------------------
  # Scopes
  # ---------------------------------------------------------------------------
  scope :today_arrivals,  -> { status_confirmed.where(check_in: Date.today) }
  scope :today_departures, -> { status_checked_in.where(check_out: Date.today) }
  scope :active,  -> { where(status: %w[pending confirmed checked_in]) }
  scope :recent,  -> { order(created_at: :desc) }

  # ---------------------------------------------------------------------------
  # Instance methods
  # ---------------------------------------------------------------------------

  # Returns the number of nights for this booking.
  def nights
    return 0 unless check_in && check_out

    (check_out - check_in).to_i
  end

  # Returns true when this booking's dates overlap with the given date range.
  def overlaps_with?(other_check_in, other_check_out)
    check_in < other_check_out && check_out > other_check_in
  end

  # ---------------------------------------------------------------------------
  # Private
  # ---------------------------------------------------------------------------
  private

  def check_out_after_check_in
    return unless check_in && check_out

    errors.add(:check_out, 'must be after check-in date') if check_out <= check_in
  end

  # Uses SELECT FOR UPDATE SKIP LOCKED to prevent double-booking under concurrency.
  def room_availability
    return unless room && check_in && check_out

    conflicting = room.bookings
                      .where.not(status: %w[cancelled checked_out])
                      .where.not(id: id)
                      .where('check_in < ? AND check_out > ?', check_out, check_in)
                      .lock('FOR UPDATE SKIP LOCKED')
                      .exists?

    errors.add(:room, 'is not available for the selected dates') if conflicting
  end

  # Ensures the booking's hotel matches the room's hotel (prevents cross-hotel booking).
  def hotel_consistency
    return unless room && hotel

    errors.add(:hotel, 'must match the room\'s hotel') if hotel_id != room.hotel_id
  end

  # Calculates and sets total_price before the record is persisted.
  def calculate_total_price
    return unless room && check_in && check_out

    self.total_price = room.price_per_night * nights
  end
end

# frozen_string_literal: true

class Booking < ApplicationRecord
  # ---------------------------------------------------------------------------
  # Associations
  # ---------------------------------------------------------------------------
  belongs_to :hotel
  belongs_to :room
  belongs_to :guest
  has_many   :payments, dependent: :destroy

  # ---------------------------------------------------------------------------
  # Enums
  # ---------------------------------------------------------------------------
  enum :status, {
    pending:     'pending',
    confirmed:   'confirmed',
    checked_in:  'checked_in',
    checked_out: 'checked_out',
    cancelled:   'cancelled',
    no_show:     'no_show'
  }, prefix: true

  # ---------------------------------------------------------------------------
  # Constants
  # ---------------------------------------------------------------------------
  VALID_TRANSITIONS = {
    'pending'     => %w[confirmed cancelled],
    'confirmed'   => %w[checked_in cancelled no_show],
    'checked_in'  => %w[checked_out],
    'checked_out' => [],
    'cancelled'   => [],
    'no_show'     => []
  }.freeze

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
  validate :valid_status_transition
  validate :cancellation_policy
  validate :minimum_stay
  validate :maximum_guests

  # ---------------------------------------------------------------------------
  # Callbacks
  # ---------------------------------------------------------------------------
  before_create :calculate_total_price
  before_create :flag_deposit_required
  before_create :set_total_amount
  before_update :update_total_amount_if_dates_changed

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

  # Sum of completed payments (excludes refunded).
  def amount_paid
    payments.completed.sum(:amount)
  end

  # Effective total: prefer total_amount, fall back to total_price for legacy bookings.
  def effective_total
    total_amount || total_price || BigDecimal('0')
  end

  # Outstanding balance: effective_total minus completed payments.
  def outstanding_balance
    [ effective_total - amount_paid, BigDecimal('0') ].max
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
                      .where.not(status: %w[cancelled checked_out no_show])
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

  # Sets total_amount = room rate * nights at booking creation.
  def set_total_amount
    return unless room && check_in && check_out

    self.total_amount = room.price_per_night * nights
  end

  # Recalculates total_amount if check_in or check_out changed during update.
  def update_total_amount_if_dates_changed
    return unless room && (check_in_changed? || check_out_changed?)
    return unless check_in && check_out

    self.total_amount = room.price_per_night * nights
  end

  # Prevents illegal status transitions (e.g. checked_out -> pending).
  # Skipped on new records since there is no previous status to transition from.
  def valid_status_transition
    return unless persisted? && status_changed?

    previous = status_was
    allowed  = VALID_TRANSITIONS.fetch(previous, [])

    unless allowed.include?(status)
      errors.add(:status, "cannot transition from '#{previous}' to '#{status}'")
    end
  end

  # Requires a cancellation_reason whenever a booking is transitioned to 'cancelled'
  # via an update. Direct creation with cancelled status (e.g. in tests/seeds) is
  # allowed without a reason.
  def cancellation_policy
    return unless status == 'cancelled' && status_changed? && persisted?
    return if cancellation_reason.present?

    errors.add(:cancellation_reason, 'is required when cancelling a booking')
  end

  # Enforces the hotel's minimum stay requirement.
  def minimum_stay
    return unless check_in && check_out

    stay_nights = (check_out - check_in).to_i
    min         = hotel.min_stay_nights

    if stay_nights < min
      errors.add(:check_out, "must be at least #{min} night(s)")
    end
  end

  # Ensures the number of guests does not exceed the room's capacity.
  def maximum_guests
    return unless room && guests_count

    if guests_count.to_i > room.capacity
      errors.add(:guests_count, "exceeds room capacity of #{room.capacity}")
    end
  end

  # Sets the deposit_required flag when the stay is longer than 7 nights.
  # The actual deposit_amount is calculated separately by BookingCreator.
  def flag_deposit_required
    return unless check_in && check_out

    self.deposit_required = (check_out - check_in).to_i > 7
  end
end

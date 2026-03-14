# frozen_string_literal: true

class Room < ApplicationRecord
  # ---------------------------------------------------------------------------
  # Associations
  # ---------------------------------------------------------------------------
  belongs_to :hotel
  has_many   :bookings, dependent: :restrict_with_error

  # ---------------------------------------------------------------------------
  # Enums
  # ---------------------------------------------------------------------------
  enum :room_type, {
    single: 'single',
    double: 'double',
    suite:  'suite',
    deluxe: 'deluxe'
  }, prefix: true

  enum :status, {
    available:   'available',
    occupied:    'occupied',
    cleaning:    'cleaning',
    maintenance: 'maintenance'
  }, prefix: true

  # ---------------------------------------------------------------------------
  # Validations
  # ---------------------------------------------------------------------------
  validates :number,          presence: true
  validates :floor,           presence: true
  validates :room_type,       presence: true
  validates :capacity,        presence: true
  validates :price_per_night, presence: true
  validates :status,          presence: true
  validates :hotel,           presence: true

  validates :number, uniqueness: { scope: :hotel_id, message: 'already exists in this hotel' }

  validates :capacity, numericality: { greater_than: 0 }, allow_nil: true

  validates :price_per_night, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true

  # ---------------------------------------------------------------------------
  # Scopes
  # ---------------------------------------------------------------------------

  # Returns rooms that have no pending, confirmed, or checked_in bookings
  # overlapping the given check_in..check_out date range.
  #
  # Includes `pending` so that rooms held by unconfirmed bookings are hidden
  # from availability results during the window between booking creation and
  # payment confirmation, preventing double-reservations.
  scope :available_for, ->(check_in, check_out) {
    where.not(
      id: joins(:bookings)
            .where(bookings: { status: %w[pending confirmed checked_in] })
            .where('bookings.check_in < ? AND bookings.check_out > ?', check_out, check_in)
            .select('rooms.id')
    )
  }

  # ---------------------------------------------------------------------------
  # Instance methods
  # ---------------------------------------------------------------------------

  # Returns a human-readable display name for the room.
  def display_name
    "Room #{number} (#{room_type.humanize})"
  end
end

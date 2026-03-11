# frozen_string_literal: true

class Hotel < ApplicationRecord
  # ---------------------------------------------------------------------------
  # Active Storage
  # ---------------------------------------------------------------------------
  has_one_attached :logo

  # ---------------------------------------------------------------------------
  # Associations
  # ---------------------------------------------------------------------------
  has_many :rooms,    dependent: :destroy
  has_many :bookings, dependent: :destroy
  has_many :guests,   through: :bookings
  has_many :users,    dependent: :nullify

  # ---------------------------------------------------------------------------
  # Validations
  # ---------------------------------------------------------------------------
  validates :name,    presence: true
  validates :address, presence: true
  validates :phone,   presence: true
  validates :email,   presence: true, uniqueness: { case_sensitive: false }

  validates :email, format: {
    with: URI::MailTo::EMAIL_REGEXP,
    message: 'is not a valid email address'
  }, allow_blank: true

  validates :phone, format: {
    with: /\A[\d\s\+\-\(\)\.]{7,20}\z/,
    message: 'is not a valid phone number'
  }, allow_blank: true

  validates :min_stay_nights, numericality: { only_integer: true, greater_than: 0 }
  validates :check_in_time,   presence: true
  validates :check_out_time,  presence: true

  # ---------------------------------------------------------------------------
  # Instance methods
  # ---------------------------------------------------------------------------

  # Returns the current occupancy rate as a percentage Float.
  # Returns 0.0 when the hotel has no rooms.
  def current_occupancy_rate
    total = rooms.count
    return 0.0 if total.zero?

    occupied = rooms.status_occupied.count
    (occupied.to_f / total * 100).round(2)
  end
end

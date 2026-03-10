# frozen_string_literal: true

class Guest < ApplicationRecord
  # ---------------------------------------------------------------------------
  # Associations
  # ---------------------------------------------------------------------------
  has_many :bookings, dependent: :restrict_with_error

  # ---------------------------------------------------------------------------
  # Enums
  # ---------------------------------------------------------------------------
  enum :id_type, {
    passport:        'passport',
    national_id:     'national_id',
    drivers_license: 'drivers_license'
  }, prefix: true

  # ---------------------------------------------------------------------------
  # Validations
  # ---------------------------------------------------------------------------
  validates :first_name, presence: true
  validates :last_name,  presence: true
  validates :email,      presence: true, uniqueness: { case_sensitive: false }

  validates :email, format: {
    with: URI::MailTo::EMAIL_REGEXP,
    message: 'is not a valid email address'
  }, allow_blank: true

  validates :id_number, presence: true, if: -> { id_type.present? }

  # ---------------------------------------------------------------------------
  # Scopes
  # ---------------------------------------------------------------------------

  # Full-name or email search, case-insensitive.
  scope :search, ->(q) {
    where(
      'LOWER(first_name || \' \' || last_name) LIKE ? OR LOWER(email) LIKE ?',
      "%#{q.downcase}%",
      "%#{q.downcase}%"
    )
  }

  # ---------------------------------------------------------------------------
  # Instance methods
  # ---------------------------------------------------------------------------

  # Returns the guest's full name.
  def full_name
    "#{first_name} #{last_name}"
  end
end

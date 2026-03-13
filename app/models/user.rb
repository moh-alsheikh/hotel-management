# frozen_string_literal: true

class User < ApplicationRecord
  # Include default devise modules for hotel staff authentication
  devise :database_authenticatable,
         :registerable,
         :recoverable,
         :rememberable,
         :validatable,
         :lockable,
         :trackable,
         :timeoutable

  # ---------------------------------------------------------------------------
  # Enums
  # ---------------------------------------------------------------------------
  # String-backed enum — values stored as-is in the DB role column.
  # Order: least-privileged first, most-privileged last.
  #   receptionist (0) → housekeeping (1) → manager (2) → admin (3) → guest (4)
  # Note: guest is a portal-access role, not a staff role.
  enum :role, {
    receptionist: "receptionist",
    housekeeping: "housekeeping",
    manager:      "manager",
    admin:        "admin",
    guest:        "guest"
  }, prefix: false

  # ---------------------------------------------------------------------------
  # Associations
  # ---------------------------------------------------------------------------
  # optional: true — an admin user may not be scoped to a single hotel
  belongs_to :hotel, optional: true

  # ---------------------------------------------------------------------------
  # Validations
  # ---------------------------------------------------------------------------
  validates :first_name, presence: true, length: { maximum: 100 }
  validates :last_name,  presence: true, length: { maximum: 100 }
  validates :role,       presence: true, inclusion: { in: roles.keys }

  # ---------------------------------------------------------------------------
  # Scopes
  # ---------------------------------------------------------------------------
  scope :active, -> { where(active: true) }
  scope :staff,  -> { where.not(role: "guest") }

  # ---------------------------------------------------------------------------
  # Instance methods
  # ---------------------------------------------------------------------------

  # Returns the user's full display name.
  def full_name
    "#{first_name} #{last_name}".strip
  end

  # Admins, managers, and receptionists manage bookings.
  def can_manage_bookings?
    admin? || manager? || receptionist?
  end

  # Admins, managers, receptionists, and housekeeping staff can manage rooms.
  def can_manage_rooms?
    admin? || manager? || receptionist? || housekeeping?
  end
end

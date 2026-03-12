# frozen_string_literal: true

# AvailabilityPolicy
# ------------------
# Governs access to the availability search feature.
#
# Permitted roles: admin, manager, receptionist, housekeeping, and guest.
#
# Security guarantees for guest access
# --------------------------------------
# Guests are explicitly granted read-only access to the availability search.
# The following layered controls ensure no sensitive data leaks:
#
#   1. Hotel isolation — AvailabilityController uses `current_hotel`, which
#      resolves to `current_user.hotel`. A guest user can only ever see rooms
#      that belong to their own hotel. Cross-hotel data access is structurally
#      impossible.
#
#   2. Available-rooms-only — AvailabilityQuery only returns rooms that are NOT
#      in a blocking booking status (pending/confirmed/checked_in) and NOT in
#      maintenance. Guests cannot infer which rooms are occupied or who is
#      staying in them.
#
#   3. No booking creation — BookingPolicy#create? returns false for guests.
#      The "Book this room" button is hidden in the view via `policy(Booking.new).create?`,
#      so guests see a "Contact reception to book" prompt instead. Even if a
#      guest crafted a direct POST to /bookings they would receive a 403.
#
#   4. Read-only controller — AvailabilityController only exposes GET/index.
#      No mutation is possible through this surface.
#
# No Scope class is required because AvailabilityController uses AvailabilityQuery
# directly rather than policy_scope.
class AvailabilityPolicy < ApplicationPolicy
  def index?
    admin? || manager? || receptionist? || housekeeping? || user.guest?
  end
end

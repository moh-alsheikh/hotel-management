# frozen_string_literal: true

# =============================================================================
# Skeleton — implement in TASK-007
# =============================================================================
#
# AvailabilityQuery
# -----------------
# Read-only query service that returns an ActiveRecord::Relation of Room
# records that are available for a given hotel and date range.
#
# Architecture contract (ADR-002):
#
#   AvailabilityQuery.call(hotel:, check_in:, check_out:, room_type: nil)
#   => ActiveRecord::Relation<Room>
#
# Design decisions and assumptions
# ----------------------------------
# 1. Plain Ruby object — does NOT inherit from ApplicationRecord.
#    Services must never own persistence concerns. This keeps the class cheap
#    to instantiate and easy to test without a full Rails stack.
#
# 2. The public surface is a single `.call` class method that instantiates the
#    service and delegates to the `#call` instance method. This follows the
#    "callable service object" convention used across this codebase, makes
#    callers terse, and keeps the instance lifecycle fully internal.
#
# 3. Returns a plain AR relation. Callers are free to chain additional scopes
#    (e.g. `.order(price_per_night: :asc).limit(10)`). The service MUST NOT
#    call `.to_a`, `.load`, or any other method that forces evaluation.
#
# 4. Booking statuses to exclude: `pending`, `confirmed`, `checked_in`.
#    IMPORTANT: The existing Room.available_for scope (app/models/room.rb:50)
#    only excludes `confirmed` and `checked_in`. It does NOT exclude `pending`.
#    TASK-007 must update that scope (or bypass it here) to include `pending`
#    so that rooms held by unconfirmed bookings are also hidden from results.
#    See #booked_room_ids below for the intended implementation.
#
# 5. `room_type` filtering is optional. When provided the raw enum string value
#    must be passed (e.g. "suite", "double"). The Room enum is declared with
#    `prefix: true`, so the AR `.where(room_type: ...)` call must use the
#    underlying string column values, NOT the prefixed predicate methods.
#    The Room enum strings are: single, double, suite, deluxe.
#
# 6. Scoping to a specific hotel is mandatory. Every query begins with
#    `hotel.rooms` to guarantee cross-hotel data leakage is impossible at the
#    query layer, even if the caller does something unexpected.
#
# Usage
# ------
#   # Basic — all available rooms for a hotel:
#   rooms = AvailabilityQuery.call(
#     hotel:     hotel,
#     check_in:  Date.parse("2026-04-01"),
#     check_out: Date.parse("2026-04-05")
#   )
#
#   # With room type filter:
#   rooms = AvailabilityQuery.call(
#     hotel:     hotel,
#     check_in:  Date.parse("2026-04-01"),
#     check_out: Date.parse("2026-04-05"),
#     room_type: "suite"
#   )
#
#   # Callers may chain further scopes on the returned relation:
#   rooms.order(price_per_night: :asc).limit(5)
#
class AvailabilityQuery
  # ---------------------------------------------------------------------------
  # Class interface
  # ---------------------------------------------------------------------------

  # Convenience entry point. Instantiates the service and invokes #call.
  #
  # @param hotel      [Hotel]   the hotel whose rooms are queried — required.
  # @param check_in   [Date]    the first night of the stay (inclusive).
  # @param check_out  [Date]    the departure date (exclusive — guest is gone by
  #                             midnight of this date). Must be after check_in.
  # @param room_type  [String, nil] optional raw enum value from Room::ROOM_TYPES
  #                             ("single", "double", "suite", "deluxe"). When
  #                             nil all room types are returned.
  #
  # @return [ActiveRecord::Relation<Room>]
  #
  def self.call(hotel:, check_in:, check_out:, room_type: nil)
    new(hotel: hotel, check_in: check_in, check_out: check_out, room_type: room_type).call
  end

  # ---------------------------------------------------------------------------
  # Initializer
  # ---------------------------------------------------------------------------

  # @param hotel      [Hotel]        see .call
  # @param check_in   [Date]         see .call
  # @param check_out  [Date]         see .call
  # @param room_type  [String, nil]  see .call
  #
  def initialize(hotel:, check_in:, check_out:, room_type: nil)
    @hotel     = hotel
    @check_in  = check_in
    @check_out = check_out
    @room_type = room_type
  end

  # ---------------------------------------------------------------------------
  # Public instance interface
  # ---------------------------------------------------------------------------

  # Executes the availability query and returns the result relation.
  #
  # Starts from #base_scope (hotel-scoped, non-maintenance rooms), excludes
  # any room that has an overlapping blocking booking via #booked_room_ids,
  # and optionally filters by room_type.
  #
  # Returns the relation unevaluated so callers can chain further scopes.
  #
  # @return [ActiveRecord::Relation<Room>]
  #
  def call
    scope = base_scope
    scope = scope.where.not(id: booked_room_ids) if booked_room_ids.exists?
    scope = scope.where(room_type: @room_type) if @room_type.present?
    scope
  end

  # ---------------------------------------------------------------------------
  # Private helpers
  # ---------------------------------------------------------------------------

  private

  # Returns an AR relation (used as a subquery) of room IDs that must be
  # excluded because they have at least one overlapping booking in a blocking
  # status during the requested date range.
  #
  # Blocking statuses: pending, confirmed, checked_in.
  #
  # Overlap condition (half-open interval arithmetic — standard hotel convention):
  #   booking.check_in  < requested_check_out   AND
  #   booking.check_out > requested_check_in
  #
  # This correctly handles same-day turnovers: a room where the previous guest
  # checks out on April 5 IS available for a new guest checking in on April 5.
  #
  # Implemented as a subquery relation (not .pluck) so the exclusion is folded
  # into a single SQL statement and no intermediate array is allocated.
  #
  # @return [ActiveRecord::Relation]  — intended for use inside `.where.not(id: ...)`
  #
  def booked_room_ids
    Booking
      .where(hotel: @hotel, status: %w[pending confirmed checked_in])
      .where('check_in < ? AND check_out > ?', @check_out, @check_in)
      .select(:room_id)
  end

  # Returns the base AR relation scoped to the hotel, excluding rooms that are
  # in maintenance (and therefore never bookable regardless of date overlap).
  #
  # Starting every query with `@hotel.rooms` enforces hotel-level data isolation
  # at the query layer — even if a caller passes the wrong room_type, rooms
  # from another hotel cannot surface.
  #
  # @return [ActiveRecord::Relation<Room>]
  #
  def base_scope
    @hotel.rooms.where.not(status: %w[maintenance])
  end

  # ---------------------------------------------------------------------------
  # Frozen attribute readers
  # ---------------------------------------------------------------------------

  # Expose ivars as private readers for use in helpers. Declared after `private`
  # so they are not part of the public interface.
  attr_reader :hotel, :check_in, :check_out, :room_type
end

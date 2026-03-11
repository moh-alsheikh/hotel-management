# frozen_string_literal: true

# BookingConfirmationJob delivers the booking confirmation email asynchronously
# via Solid Queue. It is enqueued by BookingCreator immediately after a booking
# transitions to :confirmed status.
#
# The job receives only the booking ID (not the object itself) so that Active
# Job can safely serialize and deserialize it across the queue boundary. A fresh
# Booking record — with guest, room, and hotel eager-loaded — is fetched inside
# the job to avoid stale data.
#
# A guard clause returns early if the record is not found (e.g. the booking was
# deleted between enqueue and execution) rather than raising, which would cause
# unnecessary retries for a condition that cannot self-heal.
#
class BookingConfirmationJob < ApplicationJob
  queue_as :default

  # @param booking_id [Integer] the persisted Booking#id
  def perform(booking_id)
    booking = Booking.includes(:guest, :room, :hotel).find_by(id: booking_id)
    return unless booking

    BookingMailer.confirmation(booking).deliver_now
  end
end

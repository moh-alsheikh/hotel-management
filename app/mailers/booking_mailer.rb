# frozen_string_literal: true

# BookingMailer handles all guest-facing transactional email for booking
# lifecycle events. Every action receives a fully-loaded Booking (with guest,
# room, and hotel associations already eager-loaded by the calling job).
#
# Delivery is always initiated from a background job — never inline from a
# controller — so the request/response cycle is never blocked.
#
class BookingMailer < ApplicationMailer
  # Sends a booking confirmation to the guest immediately after a booking is
  # created and transitions to :confirmed status. Enqueued by
  # BookingConfirmationJob.
  #
  # @param booking [Booking] a confirmed booking with guest, room, hotel loaded
  #
  def confirmation(booking)
    @booking = booking
    @guest   = booking.guest
    @room    = booking.room
    @hotel   = booking.hotel

    subject = "Booking Confirmed — #{@hotel.name} Room #{@room.number} | " \
              "#{@booking.check_in.strftime('%b %d')}–#{@booking.check_out.strftime('%b %d, %Y')}"

    mail(to: @guest.email, subject: subject)
  end

  # Sends a cancellation notice to the guest when a booking is cancelled.
  # Full implementation is handled in TASK-020.
  #
  # @param booking [Booking] a cancelled booking with guest, room, hotel loaded
  #
  def cancellation(booking)
    @booking = booking
    @guest   = booking.guest
    @room    = booking.room
    @hotel   = booking.hotel

    mail(
      to:      @guest.email,
      subject: "Your Booking Has Been Cancelled — #{@hotel.name}"
    )
  end

  # Sends a checkout confirmation / stay receipt to the guest after they have
  # checked out. Called via deliver_later from BookingsController#check_out.
  #
  # @param booking [Booking] a checked_out booking with guest, room, hotel loaded
  #
  def checkout_confirmation(booking)
    @booking = booking
    @guest   = booking.guest
    @room    = booking.room
    @hotel   = booking.hotel

    mail(
      to:      @guest.email,
      subject: "Thank you for staying at #{@hotel.name} — Checkout Confirmation"
    )
  end
end

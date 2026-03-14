class BookingCancellationJob < ApplicationJob
  queue_as :default

  def perform(booking_id)
    booking = Booking.includes(:guest, :room, :hotel).find_by(id: booking_id)
    return unless booking

    BookingMailer.cancellation(booking).deliver_now
  end
end

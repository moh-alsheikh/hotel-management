# frozen_string_literal: true

class AddNoShowAndCancellationReasonToBookings < ActiveRecord::Migration[8.0]
  def up
    add_column :bookings, :cancellation_reason, :text

    add_check_constraint :bookings,
      "status IN ('pending', 'confirmed', 'checked_in', 'checked_out', 'cancelled', 'no_show')",
      name: "check_booking_status_valid"
  end

  def down
    remove_check_constraint :bookings, name: "check_booking_status_valid"

    remove_column :bookings, :cancellation_reason
  end
end

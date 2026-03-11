# frozen_string_literal: true

class AddPolicyColumnsToHotelsAndBookings < ActiveRecord::Migration[8.0]
  def up
    # Booking deposit columns
    add_column :bookings, :deposit_required, :boolean, null: false, default: false
    add_column :bookings, :deposit_amount,   :decimal, precision: 10, scale: 2

    # Hotel policy columns
    add_column :hotels, :min_stay_nights, :integer, null: false, default: 1
    add_column :hotels, :check_in_time,   :string,  null: false, default: '14:00'
    add_column :hotels, :check_out_time,  :string,  null: false, default: '11:00'
  end

  def down
    remove_column :bookings, :deposit_required
    remove_column :bookings, :deposit_amount

    remove_column :hotels, :min_stay_nights
    remove_column :hotels, :check_in_time
    remove_column :hotels, :check_out_time
  end
end

# frozen_string_literal: true

class AddTotalAmountToBookings < ActiveRecord::Migration[8.0]
  def change
    add_column :bookings, :total_amount, :decimal, precision: 10, scale: 2
  end
end

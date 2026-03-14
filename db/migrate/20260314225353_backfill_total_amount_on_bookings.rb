class BackfillTotalAmountOnBookings < ActiveRecord::Migration[8.0]
  def up
    execute <<~SQL
      UPDATE bookings
      SET total_amount = total_price
      WHERE total_amount IS NULL AND total_price IS NOT NULL
    SQL
  end

  def down; end
end

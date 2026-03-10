class CreateBookings < ActiveRecord::Migration[8.0]
  def change
    create_table :bookings do |t|
      t.date    :check_in,         null: false
      t.date    :check_out,        null: false
      t.integer :guests_count,     null: false, default: 1
      t.string  :status,           null: false, default: "pending"
      t.text    :special_requests
      t.decimal :total_price,      null: false, precision: 10, scale: 2

      t.references :room,  null: false, foreign_key: true
      t.references :guest, null: false, foreign_key: true
      # hotel_id is denormalized for query performance. All operational dashboards
      # filter by hotel first. Storing it avoids a join through rooms on every request.
      t.references :hotel, null: false, foreign_key: true

      t.timestamps
    end

    # Availability overlap detection: find bookings for a room within a date range
    # Used by BookingCreationService to prevent double-booking
    add_index :bookings, [ :room_id, :check_in, :check_out ],
              name: "index_bookings_on_room_and_dates"

    # Hotel dashboard: all bookings at this hotel in a given status
    add_index :bookings, [ :hotel_id, :status ]

    # Guest history: all bookings for a guest (room_id and hotel_id already indexed via references)
    add_index :bookings, :status

    # Date range queries (e.g., occupancy reports for a period)
    add_index :bookings, [ :check_in, :check_out ]

    # Checkout must be strictly after checkin — enforced at DB level
    add_check_constraint :bookings,
      "check_out > check_in",
      name: "check_checkout_after_checkin"

    # guests_count must be at least 1
    add_check_constraint :bookings,
      "guests_count > 0",
      name: "check_guests_count_positive"
  end
end

class CreateRooms < ActiveRecord::Migration[8.0]
  def change
    create_table :rooms do |t|
      t.string  :number,          null: false
      t.integer :floor,           null: false
      t.string  :room_type,       null: false
      t.integer :capacity,        null: false
      t.decimal :price_per_night, null: false, precision: 10, scale: 2
      t.jsonb   :amenities,       null: false, default: {}
      t.string  :status,          null: false, default: "available"

      t.references :hotel, null: false, foreign_key: true

      t.timestamps
    end

    # Unique room number per hotel (room numbers are hotel-scoped, not global)
    add_index :rooms, [ :hotel_id, :number ], unique: true

    # Availability query: find rooms with a given status within a hotel
    add_index :rooms, [ :hotel_id, :status ]

    # Standalone status index for cross-hotel queries (e.g. housekeeping board)
    add_index :rooms, :status

    # GIN index enables JSONB containment queries: amenities @> '{"wifi": true}'
    add_index :rooms, :amenities, using: :gin

    # Positive capacity constraint
    add_check_constraint :rooms,
      "capacity > 0",
      name: "check_room_capacity_positive"

    # Non-negative price constraint
    add_check_constraint :rooms,
      "price_per_night >= 0",
      name: "check_room_price_non_negative"
  end
end

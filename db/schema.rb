# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2026_03_14_225353) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "bookings", force: :cascade do |t|
    t.date "check_in", null: false
    t.date "check_out", null: false
    t.integer "guests_count", default: 1, null: false
    t.string "status", default: "pending", null: false
    t.text "special_requests"
    t.decimal "total_price", precision: 10, scale: 2, null: false
    t.bigint "room_id", null: false
    t.bigint "guest_id", null: false
    t.bigint "hotel_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "cancellation_reason"
    t.boolean "deposit_required", default: false, null: false
    t.decimal "deposit_amount", precision: 10, scale: 2
    t.decimal "total_amount", precision: 10, scale: 2
    t.index ["check_in", "check_out"], name: "index_bookings_on_check_in_and_check_out"
    t.index ["guest_id"], name: "index_bookings_on_guest_id"
    t.index ["hotel_id", "status"], name: "index_bookings_on_hotel_id_and_status"
    t.index ["hotel_id"], name: "index_bookings_on_hotel_id"
    t.index ["room_id", "check_in", "check_out"], name: "index_bookings_on_room_and_dates"
    t.index ["room_id"], name: "index_bookings_on_room_id"
    t.index ["status"], name: "index_bookings_on_status"
    t.check_constraint "check_out > check_in", name: "check_checkout_after_checkin"
    t.check_constraint "guests_count > 0", name: "check_guests_count_positive"
    t.check_constraint "status::text = ANY (ARRAY['pending'::character varying, 'confirmed'::character varying, 'checked_in'::character varying, 'checked_out'::character varying, 'cancelled'::character varying, 'no_show'::character varying]::text[])", name: "check_booking_status_valid"
  end

  create_table "guests", force: :cascade do |t|
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.string "email", null: false
    t.string "phone"
    t.string "id_type"
    t.string "id_number"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_guests_on_email", unique: true
  end

  create_table "hotels", force: :cascade do |t|
    t.string "name", null: false
    t.text "address", null: false
    t.string "phone", null: false
    t.string "email", null: false
    t.string "timezone", default: "UTC", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "min_stay_nights", default: 1, null: false
    t.string "check_in_time", default: "14:00", null: false
    t.string "check_out_time", default: "11:00", null: false
    t.index ["email"], name: "index_hotels_on_email", unique: true
  end

  create_table "payments", force: :cascade do |t|
    t.bigint "booking_id", null: false
    t.bigint "received_by_id", null: false
    t.decimal "amount", precision: 10, scale: 2, null: false
    t.string "payment_method", null: false
    t.datetime "payment_date", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.text "notes"
    t.string "status", default: "completed", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["booking_id", "payment_date"], name: "index_payments_on_booking_id_and_payment_date"
    t.index ["booking_id"], name: "index_payments_on_booking_id"
    t.index ["payment_date"], name: "index_payments_on_payment_date"
    t.index ["received_by_id"], name: "index_payments_on_received_by_id"
    t.index ["status"], name: "index_payments_on_status"
    t.check_constraint "amount > 0::numeric", name: "check_payment_amount_positive"
  end

  create_table "rooms", force: :cascade do |t|
    t.string "number", null: false
    t.integer "floor", null: false
    t.string "room_type", null: false
    t.integer "capacity", null: false
    t.decimal "price_per_night", precision: 10, scale: 2, null: false
    t.jsonb "amenities", default: {}, null: false
    t.string "status", default: "available", null: false
    t.bigint "hotel_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["amenities"], name: "index_rooms_on_amenities", using: :gin
    t.index ["hotel_id", "number"], name: "index_rooms_on_hotel_id_and_number", unique: true
    t.index ["hotel_id", "status"], name: "index_rooms_on_hotel_id_and_status"
    t.index ["hotel_id"], name: "index_rooms_on_hotel_id"
    t.index ["status"], name: "index_rooms_on_status"
    t.check_constraint "capacity > 0", name: "check_room_capacity_positive"
    t.check_constraint "price_per_night >= 0::numeric", name: "check_room_price_non_negative"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.integer "sign_in_count", default: 0, null: false
    t.datetime "current_sign_in_at"
    t.datetime "last_sign_in_at"
    t.string "current_sign_in_ip"
    t.string "last_sign_in_ip"
    t.integer "failed_attempts", default: 0, null: false
    t.string "unlock_token"
    t.datetime "locked_at"
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.string "role", default: "receptionist", null: false
    t.integer "hotel_id"
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["hotel_id"], name: "index_users_on_hotel_id"
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
    t.index ["unlock_token"], name: "index_users_on_unlock_token", unique: true
    t.check_constraint "role::text = ANY (ARRAY['admin'::text, 'manager'::text, 'receptionist'::text, 'housekeeping'::text, 'guest'::text])", name: "check_user_role_valid"
  end

  add_foreign_key "bookings", "guests"
  add_foreign_key "bookings", "hotels"
  add_foreign_key "bookings", "rooms"
  add_foreign_key "payments", "bookings"
  add_foreign_key "payments", "users", column: "received_by_id"
  add_foreign_key "rooms", "hotels"
  add_foreign_key "users", "hotels"
end

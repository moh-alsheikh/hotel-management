# frozen_string_literal: true

# =============================================================================
# Seeds — Hotel Management System
# Run with: rails db:seed
# Idempotent: uses find_or_create_by throughout
#
# NOTE: Credentials below are for DEVELOPMENT / DEMO use only.
# Never use these accounts or passwords in a production environment.
# =============================================================================

puts '== Seeding hotel management system =='

# -----------------------------------------------------------------------------
# 1. Hotel
# -----------------------------------------------------------------------------
puts "\n-- Creating hotel..."

hotel = Hotel.find_or_create_by!(email: 'info@grandpalace.com') do |h|
  h.name     = 'Grand Palace Hotel'
  h.address  = '1 Palace Boulevard, Luxury District, New York, NY 10001'
  h.phone    = '+1-212-555-0100'
  h.timezone = 'America/New_York'
end

puts "   Hotel: #{hotel.name} (id=#{hotel.id})"

# -----------------------------------------------------------------------------
# 2. Rooms — 20 rooms across 4 floors
# -----------------------------------------------------------------------------
puts "\n-- Creating rooms..."

room_definitions = [
  # Floor 1
  { number: '101', floor: 1, room_type: 'single', capacity: 1, price_per_night: 89.00,
    amenities: { wifi: true, tv: true, air_conditioning: true }, status: 'available' },
  { number: '102', floor: 1, room_type: 'single', capacity: 1, price_per_night: 89.00,
    amenities: { wifi: true, tv: true, air_conditioning: true }, status: 'available' },
  { number: '103', floor: 1, room_type: 'double', capacity: 2, price_per_night: 149.00,
    amenities: { wifi: true, tv: true, air_conditioning: true, minibar: true }, status: 'available' },
  { number: '104', floor: 1, room_type: 'double', capacity: 2, price_per_night: 149.00,
    amenities: { wifi: true, tv: true, air_conditioning: true, minibar: true }, status: 'cleaning' },
  { number: '105', floor: 1, room_type: 'single', capacity: 1, price_per_night: 89.00,
    amenities: { wifi: true, tv: true }, status: 'maintenance' },

  # Floor 2
  { number: '201', floor: 2, room_type: 'double', capacity: 2, price_per_night: 159.00,
    amenities: { wifi: true, tv: true, air_conditioning: true, minibar: true }, status: 'available' },
  { number: '202', floor: 2, room_type: 'double', capacity: 2, price_per_night: 159.00,
    amenities: { wifi: true, tv: true, air_conditioning: true, minibar: true }, status: 'occupied' },
  { number: '203', floor: 2, room_type: 'deluxe', capacity: 2, price_per_night: 249.00,
    amenities: { wifi: true, tv: true, air_conditioning: true, minibar: true, jacuzzi: true },
    status: 'available' },
  { number: '204', floor: 2, room_type: 'deluxe', capacity: 2, price_per_night: 249.00,
    amenities: { wifi: true, tv: true, air_conditioning: true, minibar: true, jacuzzi: true },
    status: 'occupied' },
  { number: '205', floor: 2, room_type: 'double', capacity: 2, price_per_night: 159.00,
    amenities: { wifi: true, tv: true, air_conditioning: true }, status: 'available' },

  # Floor 3
  { number: '301', floor: 3, room_type: 'deluxe', capacity: 2, price_per_night: 279.00,
    amenities: { wifi: true, tv: true, air_conditioning: true, minibar: true, balcony: true },
    status: 'available' },
  { number: '302', floor: 3, room_type: 'deluxe', capacity: 2, price_per_night: 279.00,
    amenities: { wifi: true, tv: true, air_conditioning: true, minibar: true, balcony: true },
    status: 'occupied' },
  { number: '303', floor: 3, room_type: 'suite', capacity: 4, price_per_night: 499.00,
    amenities: { wifi: true, tv: true, air_conditioning: true, minibar: true, balcony: true,
                 living_room: true, kitchen: true }, status: 'available' },
  { number: '304', floor: 3, room_type: 'suite', capacity: 4, price_per_night: 499.00,
    amenities: { wifi: true, tv: true, air_conditioning: true, minibar: true, balcony: true,
                 living_room: true, kitchen: true }, status: 'cleaning' },
  { number: '305', floor: 3, room_type: 'deluxe', capacity: 2, price_per_night: 279.00,
    amenities: { wifi: true, tv: true, air_conditioning: true, minibar: true }, status: 'available' },

  # Floor 4 — Premium
  { number: '401', floor: 4, room_type: 'suite', capacity: 4, price_per_night: 599.00,
    amenities: { wifi: true, tv: true, air_conditioning: true, minibar: true, balcony: true,
                 living_room: true, kitchen: true, jacuzzi: true }, status: 'available' },
  { number: '402', floor: 4, room_type: 'suite', capacity: 4, price_per_night: 599.00,
    amenities: { wifi: true, tv: true, air_conditioning: true, minibar: true, balcony: true,
                 living_room: true, kitchen: true, jacuzzi: true }, status: 'occupied' },
  { number: '403', floor: 4, room_type: 'suite', capacity: 6, price_per_night: 799.00,
    amenities: { wifi: true, tv: true, air_conditioning: true, minibar: true, balcony: true,
                 living_room: true, kitchen: true, jacuzzi: true, butler_service: true },
    status: 'available' },
  { number: '404', floor: 4, room_type: 'suite', capacity: 6, price_per_night: 799.00,
    amenities: { wifi: true, tv: true, air_conditioning: true, minibar: true, balcony: true,
                 living_room: true, kitchen: true, jacuzzi: true, butler_service: true },
    status: 'maintenance' },
  { number: 'PH1', floor: 4, room_type: 'suite', capacity: 8, price_per_night: 1499.00,
    amenities: { wifi: true, tv: true, air_conditioning: true, minibar: true, balcony: true,
                 living_room: true, kitchen: true, jacuzzi: true, butler_service: true,
                 private_pool: true }, status: 'available' }
]

rooms = room_definitions.map do |attrs|
  room = Room.find_or_create_by!(hotel: hotel, number: attrs[:number]) do |r|
    r.floor           = attrs[:floor]
    r.room_type       = attrs[:room_type]
    r.capacity        = attrs[:capacity]
    r.price_per_night = attrs[:price_per_night]
    r.amenities       = attrs[:amenities]
    r.status          = attrs[:status]
  end
  puts "   Room #{room.number}: #{room.room_type} on floor #{room.floor} — #{room.status}"
  room
end

# -----------------------------------------------------------------------------
# 3. Staff users
# -----------------------------------------------------------------------------
puts "\n-- Creating staff users..."

admin = User.find_or_create_by!(email: 'admin@hotel.com') do |u|
  u.first_name = 'Admin'
  u.last_name  = 'User'
  u.password   = 'Password123!'
  u.role       = 'admin'
  u.hotel      = hotel
  u.active     = true
end
puts "   Admin:        #{admin.email}"

# Manager — oversees day-to-day operations, manages bookings and rooms,
# views reports. Cannot change hotel-level settings (admin only).
manager = User.find_or_create_by!(email: 'manager@hotel.com') do |u|
  u.first_name = 'Operations'
  u.last_name  = 'Manager'
  u.password   = 'Password123!'
  u.role       = 'manager'
  u.hotel      = hotel
  u.active     = true
end
puts "   Manager:      #{manager.email}"

receptionist = User.find_or_create_by!(email: 'reception@hotel.com') do |u|
  u.first_name = 'Front'
  u.last_name  = 'Desk'
  u.password   = 'Password123!'
  u.role       = 'receptionist'
  u.hotel      = hotel
  u.active     = true
end
puts "   Receptionist: #{receptionist.email}"

housekeeping = User.find_or_create_by!(email: 'housekeeping@hotel.com') do |u|
  u.first_name = 'House'
  u.last_name  = 'Keeper'
  u.password   = 'Password123!'
  u.role       = 'housekeeping'
  u.hotel      = hotel
  u.active     = true
end
puts "   Housekeeping: #{housekeeping.email}"

# Guest user account — allows a guest to log in and check room availability.
# This is a User (login account) separate from a Guest profile (CRM record).
# Confirmation emails are sent to the Guest profile's email, not this login email.
guest_user = User.find_or_create_by!(email: 'guest@hotel.com') do |u|
  u.first_name = 'James'
  u.last_name  = 'Morrison'
  u.password   = 'Password123!'
  u.role       = 'guest'
  u.hotel      = hotel
  u.active     = true
end
puts "   Guest user:   #{guest_user.email}"

# -----------------------------------------------------------------------------
# 4. Guests
# -----------------------------------------------------------------------------
puts "\n-- Creating guests..."

guest_data = [
  { first_name: 'James',     last_name: 'Morrison',  email: 'james.morrison@email.com',
    phone: '+1-555-0201', id_type: 'passport',        id_number: 'P12345678' },
  { first_name: 'Sophia',    last_name: 'Chen',       email: 'sophia.chen@email.com',
    phone: '+1-555-0202', id_type: 'national_id',     id_number: 'N87654321' },
  { first_name: 'Oliver',    last_name: 'Bennett',    email: 'oliver.bennett@email.com',
    phone: '+44-7700-900203', id_type: 'passport',    id_number: 'GB1234567' },
  { first_name: 'Isabella',  last_name: 'Rodriguez',  email: 'isabella.rodriguez@email.com',
    phone: '+1-555-0204', id_type: 'drivers_license', id_number: 'DL9876543' },
  { first_name: 'Liam',      last_name: 'Thompson',   email: 'liam.thompson@email.com',
    phone: '+1-555-0205', id_type: 'passport',        id_number: 'P55566677' },
  { first_name: 'Emma',      last_name: 'Watkins',    email: 'emma.watkins@email.com',
    phone: '+61-400-111-222', id_type: 'passport',    id_number: 'AU7654321' },
  { first_name: 'Noah',      last_name: 'Garcia',     email: 'noah.garcia@email.com',
    phone: '+1-555-0207', id_type: 'national_id',     id_number: 'N11223344' },
  { first_name: 'Ava',       last_name: 'Patel',      email: 'ava.patel@email.com',
    phone: '+91-98765-43210', id_type: 'passport',    id_number: 'IN3456789' },
  { first_name: 'William',   last_name: 'Johnson',    email: 'william.johnson@email.com',
    phone: '+1-555-0209', id_type: 'drivers_license', id_number: 'DL1122334' },
  { first_name: 'Charlotte', last_name: 'Davis',      email: 'charlotte.davis@email.com',
    phone: '+1-555-0210', id_type: 'passport',        id_number: 'P99887766' }
]

guests = guest_data.map do |attrs|
  guest = Guest.find_or_create_by!(email: attrs[:email]) do |g|
    g.first_name = attrs[:first_name]
    g.last_name  = attrs[:last_name]
    g.phone      = attrs[:phone]
    g.id_type    = attrs[:id_type]
    g.id_number  = attrs[:id_number]
  end
  puts "   Guest: #{guest.full_name} (#{guest.email})"
  guest
end

# -----------------------------------------------------------------------------
# 5. Bookings — 15 bookings with mixed statuses
# -----------------------------------------------------------------------------
puts "\n-- Creating bookings..."

today = Date.today

# Helper: find or build a booking. Bypasses room_availability validation for seed
# data (statuses like checked_out would fail the on: :create validator since the
# dates may overlap with themselves on re-seed). Uses find_or_create_by on the
# unique combination of room + guest + check_in.
def seed_booking(hotel:, room:, guest:, check_in:, check_out:, guests_count:,
                 status:, special_requests: nil)
  existing = Booking.find_by(room: room, guest: guest, check_in: check_in)
  if existing
    puts "   (skipped — already exists)"
    return existing
  end

  booking = Booking.new(
    hotel:            hotel,
    room:             room,
    guest:            guest,
    check_in:         check_in,
    check_out:        check_out,
    guests_count:     guests_count,
    status:           status,
    special_requests: special_requests,
    total_price:      room.price_per_night * (check_out - check_in).to_i
  )
  # Skip room_availability validation (seed data bypasses availability check)
  booking.save!(validate: false)
  booking
end

bookings_spec = [
  # Today's arrivals (confirmed, check_in: today)
  { room: rooms[0],  guest: guests[0], check_in: today,      check_out: today + 3,
    guests_count: 1, status: 'confirmed', special_requests: 'Late check-in around 10 PM' },
  { room: rooms[2],  guest: guests[1], check_in: today,      check_out: today + 2,
    guests_count: 2, status: 'confirmed', special_requests: 'Extra pillows please' },

  # Today's departures (checked_in, check_out: today)
  { room: rooms[6],  guest: guests[2], check_in: today - 3,  check_out: today,
    guests_count: 2, status: 'checked_in', special_requests: nil },
  { room: rooms[8],  guest: guests[3], check_in: today - 2,  check_out: today,
    guests_count: 1, status: 'checked_in', special_requests: 'Early checkout at 8 AM' },

  # Currently checked-in (mid-stay)
  { room: rooms[11], guest: guests[4], check_in: today - 1,  check_out: today + 2,
    guests_count: 2, status: 'checked_in', special_requests: nil },
  { room: rooms[16], guest: guests[5], check_in: today - 2,  check_out: today + 1,
    guests_count: 3, status: 'checked_in', special_requests: 'Baby cot required' },

  # Upcoming confirmed
  { room: rooms[5],  guest: guests[6], check_in: today + 5,  check_out: today + 8,
    guests_count: 2, status: 'confirmed', special_requests: nil },
  { room: rooms[12], guest: guests[7], check_in: today + 7,  check_out: today + 12,
    guests_count: 4, status: 'confirmed', special_requests: 'Honeymoon suite setup' },
  { room: rooms[14], guest: guests[8], check_in: today + 10, check_out: today + 13,
    guests_count: 2, status: 'confirmed', special_requests: nil },

  # Pending
  { room: rooms[1],  guest: guests[9], check_in: today + 3,  check_out: today + 5,
    guests_count: 1, status: 'pending', special_requests: nil },
  { room: rooms[3],  guest: guests[0], check_in: today + 14, check_out: today + 17,
    guests_count: 2, status: 'pending', special_requests: 'Non-smoking room' },

  # Checked-out historical
  { room: rooms[0],  guest: guests[2], check_in: today - 10, check_out: today - 7,
    guests_count: 1, status: 'checked_out', special_requests: nil },
  { room: rooms[7],  guest: guests[4], check_in: today - 8,  check_out: today - 5,
    guests_count: 2, status: 'checked_out', special_requests: nil },

  # Cancelled
  { room: rooms[9],  guest: guests[6], check_in: today + 1,  check_out: today + 4,
    guests_count: 2, status: 'cancelled', special_requests: nil },
  { room: rooms[15], guest: guests[8], check_in: today + 20, check_out: today + 23,
    guests_count: 2, status: 'cancelled', special_requests: 'Airport transfer needed' }
]

bookings_spec.each_with_index do |attrs, i|
  booking = seed_booking(**attrs, hotel: hotel)
  puts "   Booking ##{i + 1}: #{booking.status} — " \
       "Room #{attrs[:room].number}, #{attrs[:guest].full_name}, " \
       "#{attrs[:check_in]} → #{attrs[:check_out]}"
end

# -----------------------------------------------------------------------------
# Summary
# -----------------------------------------------------------------------------
puts "\n== Seed complete =="
puts "   Hotels:   #{Hotel.count}"
puts "   Rooms:    #{Room.count}"
puts "   Users:    #{User.count}"
puts "   Guests:   #{Guest.count}"
puts "   Bookings: #{Booking.count}"
puts ''

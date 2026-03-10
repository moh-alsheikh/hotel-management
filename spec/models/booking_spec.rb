# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Booking, type: :model do
  # ---------------------------------------------------------------------------
  # Factory sanity
  # ---------------------------------------------------------------------------
  describe 'factory' do
    it 'produces a valid booking' do
      hotel = create(:hotel)
      room  = create(:room, hotel: hotel)
      guest = create(:guest)
      booking = build(:booking, hotel: hotel, room: room, guest: guest)
      expect(booking).to be_valid
    end
  end

  # ---------------------------------------------------------------------------
  # Associations
  # ---------------------------------------------------------------------------
  describe 'associations' do
    it { is_expected.to belong_to(:hotel) }
    it { is_expected.to belong_to(:room) }
    it { is_expected.to belong_to(:guest) }
  end

  # ---------------------------------------------------------------------------
  # Validations — presence
  # ---------------------------------------------------------------------------
  describe 'validations' do
    it { is_expected.to validate_presence_of(:check_in) }
    it { is_expected.to validate_presence_of(:check_out) }
    it { is_expected.to validate_presence_of(:guests_count) }
    it { is_expected.to validate_presence_of(:status) }

    describe 'guests_count' do
      it 'is invalid when guests_count is 0' do
        hotel   = create(:hotel)
        room    = create(:room, hotel: hotel)
        booking = build(:booking, hotel: hotel, room: room, guests_count: 0)

        expect(booking).not_to be_valid
        expect(booking.errors[:guests_count]).to be_present
      end

      it 'is invalid when guests_count is negative' do
        hotel   = create(:hotel)
        room    = create(:room, hotel: hotel)
        booking = build(:booking, hotel: hotel, room: room, guests_count: -1)

        expect(booking).not_to be_valid
      end

      it 'is valid when guests_count is 1' do
        hotel   = create(:hotel)
        room    = create(:room, hotel: hotel)
        booking = build(:booking, hotel: hotel, room: room, guests_count: 1)

        expect(booking).to be_valid
      end
    end

    # -------------------------------------------------------------------------
    # Custom validator: check_out_after_check_in
    # -------------------------------------------------------------------------
    describe 'check_out must be after check_in' do
      let(:hotel) { create(:hotel) }
      let(:room)  { create(:room, hotel: hotel) }

      it 'is invalid when check_out equals check_in' do
        date    = Date.today + 5
        booking = build(:booking, hotel: hotel, room: room, check_in: date, check_out: date)

        expect(booking).not_to be_valid
        expect(booking.errors[:check_out]).to include('must be after check-in date')
      end

      it 'is invalid when check_out is before check_in' do
        booking = build(:booking,
                        hotel:      hotel,
                        room:       room,
                        check_in:   Date.today + 5,
                        check_out:  Date.today + 2)

        expect(booking).not_to be_valid
        expect(booking.errors[:check_out]).to include('must be after check-in date')
      end

      it 'is valid when check_out is after check_in' do
        booking = build(:booking,
                        hotel:      hotel,
                        room:       room,
                        check_in:   Date.today + 5,
                        check_out:  Date.today + 8)

        expect(booking).to be_valid
      end
    end

    # -------------------------------------------------------------------------
    # Custom validator: room_availability
    # -------------------------------------------------------------------------
    describe 'room_availability' do
      let(:hotel)        { create(:hotel) }
      let(:room)         { create(:room, hotel: hotel) }
      let(:check_in)     { Date.today + 10 }
      let(:check_out)    { Date.today + 13 }

      context 'when an overlapping confirmed booking already exists for the room' do
        before do
          create(:booking,
                 hotel:      hotel,
                 room:       room,
                 status:     :confirmed,
                 check_in:   check_in - 1,
                 check_out:  check_out + 1)
        end

        it 'adds an error on :room' do
          overlapping = build(:booking,
                              hotel:      hotel,
                              room:       room,
                              check_in:   check_in,
                              check_out:  check_out)

          expect(overlapping).not_to be_valid
          expect(overlapping.errors[:room]).to include('is not available for the selected dates')
        end
      end

      context 'when an overlapping checked_in booking already exists for the room' do
        before do
          create(:booking,
                 hotel:      hotel,
                 room:       room,
                 status:     :checked_in,
                 check_in:   check_in,
                 check_out:  check_out)
        end

        it 'blocks the new booking' do
          overlapping = build(:booking,
                              hotel:      hotel,
                              room:       room,
                              check_in:   check_in,
                              check_out:  check_out)

          expect(overlapping).not_to be_valid
        end
      end

      context 'when a cancelled booking occupies the same period' do
        before do
          create(:booking,
                 hotel:      hotel,
                 room:       room,
                 status:     :cancelled,
                 check_in:   check_in,
                 check_out:  check_out)
        end

        it 'does not block the new booking' do
          new_booking = build(:booking,
                              hotel:      hotel,
                              room:       room,
                              check_in:   check_in,
                              check_out:  check_out)

          expect(new_booking).to be_valid
        end
      end

      context 'when a non-overlapping booking exists for the room' do
        before do
          create(:booking,
                 hotel:      hotel,
                 room:       room,
                 status:     :confirmed,
                 check_in:   check_in - 10,
                 check_out:  check_in)
        end

        it 'does not block the new booking' do
          new_booking = build(:booking,
                              hotel:      hotel,
                              room:       room,
                              check_in:   check_in,
                              check_out:  check_out)

          expect(new_booking).to be_valid
        end
      end
    end

    # -------------------------------------------------------------------------
    # Custom validator: hotel_consistency
    # -------------------------------------------------------------------------
    describe 'hotel_consistency' do
      let(:hotel_a) { create(:hotel) }
      let(:hotel_b) { create(:hotel) }
      let(:room_b)  { create(:room, hotel: hotel_b) }

      it 'is invalid when the booking hotel does not match the room hotel' do
        booking = build(:booking,
                        hotel: hotel_a,
                        room:  room_b)

        expect(booking).not_to be_valid
        expect(booking.errors[:hotel]).to include("must match the room's hotel")
      end

      it 'is valid when the booking hotel matches the room hotel' do
        room_a  = create(:room, hotel: hotel_a)
        booking = build(:booking, hotel: hotel_a, room: room_a)

        expect(booking).to be_valid
      end
    end
  end

  # ---------------------------------------------------------------------------
  # Callbacks
  # ---------------------------------------------------------------------------
  describe 'before_create :calculate_total_price' do
    let(:hotel) { create(:hotel) }
    let(:room)  { create(:room, hotel: hotel, price_per_night: 200.00) }
    let(:guest) { create(:guest) }

    it 'sets total_price to price_per_night times the number of nights' do
      booking = create(:booking,
                       hotel:      hotel,
                       room:       room,
                       guest:      guest,
                       check_in:   Date.today + 1,
                       check_out:  Date.today + 4)

      # 3 nights * 200.00/night = 600.00
      expect(booking.total_price).to eq(600.00)
    end

    it 'calculates correctly for a single night stay' do
      booking = create(:booking,
                       hotel:      hotel,
                       room:       room,
                       guest:      guest,
                       check_in:   Date.today + 1,
                       check_out:  Date.today + 2)

      expect(booking.total_price).to eq(200.00)
    end
  end

  # ---------------------------------------------------------------------------
  # Instance methods
  # ---------------------------------------------------------------------------
  describe '#nights' do
    let(:hotel) { create(:hotel) }
    let(:room)  { create(:room, hotel: hotel) }
    let(:guest) { create(:guest) }

    it 'returns the correct number of nights between check_in and check_out' do
      booking = build(:booking,
                      hotel:     hotel,
                      room:      room,
                      guest:     guest,
                      check_in:  Date.today + 1,
                      check_out: Date.today + 5)

      expect(booking.nights).to eq(4)
    end

    it 'returns 0 when check_in is nil' do
      booking = build(:booking, hotel: hotel, room: room, guest: guest, check_in: nil, check_out: Date.today + 2)
      expect(booking.nights).to eq(0)
    end

    it 'returns 0 when check_out is nil' do
      booking = build(:booking, hotel: hotel, room: room, guest: guest, check_in: Date.today + 1, check_out: nil)
      expect(booking.nights).to eq(0)
    end
  end

  # ---------------------------------------------------------------------------
  # Scopes
  # ---------------------------------------------------------------------------
  describe '.today_arrivals' do
    let(:hotel) { create(:hotel) }
    let(:room)  { create(:room, hotel: hotel) }
    let(:guest) { create(:guest) }

    let!(:arriving_today) do
      create(:booking, :today_arrival,
             hotel:  hotel,
             room:   room,
             guest:  guest,
             status: :confirmed)
    end

    let!(:arriving_tomorrow) do
      create(:booking,
             hotel:     hotel,
             room:      create(:room, hotel: hotel),
             guest:     create(:guest),
             status:    :confirmed,
             check_in:  Date.today + 1,
             check_out: Date.today + 4)
    end

    let!(:arriving_today_but_pending) do
      create(:booking, :today_arrival,
             hotel:  hotel,
             room:   create(:room, hotel: hotel),
             guest:  create(:guest),
             status: :pending)
    end

    it 'includes confirmed bookings with a check_in date of today' do
      expect(described_class.today_arrivals).to include(arriving_today)
    end

    it 'excludes bookings arriving on a different day' do
      expect(described_class.today_arrivals).not_to include(arriving_tomorrow)
    end

    it 'excludes non-confirmed bookings even if they arrive today' do
      expect(described_class.today_arrivals).not_to include(arriving_today_but_pending)
    end
  end

  describe '.today_departures' do
    let(:hotel) { create(:hotel) }
    let(:room)  { create(:room, hotel: hotel) }
    let(:guest) { create(:guest) }

    let!(:departing_today) do
      create(:booking,
             hotel:     hotel,
             room:      room,
             guest:     guest,
             status:    :checked_in,
             check_in:  Date.today - 2,
             check_out: Date.today)
    end

    let!(:departing_tomorrow) do
      create(:booking,
             hotel:     hotel,
             room:      create(:room, hotel: hotel),
             guest:     create(:guest),
             status:    :checked_in,
             check_in:  Date.today - 1,
             check_out: Date.today + 1)
    end

    let!(:departing_today_confirmed) do
      create(:booking,
             hotel:     hotel,
             room:      create(:room, hotel: hotel),
             guest:     create(:guest),
             status:    :confirmed,
             check_in:  Date.today - 2,
             check_out: Date.today)
    end

    it 'includes checked_in bookings with a check_out date of today' do
      expect(described_class.today_departures).to include(departing_today)
    end

    it 'excludes bookings departing on a different day' do
      expect(described_class.today_departures).not_to include(departing_tomorrow)
    end

    it 'excludes bookings not in checked_in status even if they depart today' do
      expect(described_class.today_departures).not_to include(departing_today_confirmed)
    end
  end

  describe '.active' do
    let(:hotel) { create(:hotel) }
    let(:guest) { create(:guest) }

    def make_booking(status, check_in: Date.today + 1, check_out: Date.today + 3)
      create(:booking,
             hotel:     hotel,
             room:      create(:room, hotel: hotel),
             guest:     guest,
             status:    status,
             check_in:  check_in,
             check_out: check_out)
    end

    let!(:pending_booking)     { make_booking(:pending) }
    let!(:confirmed_booking)   { make_booking(:confirmed) }
    let!(:checked_in_booking)  { make_booking(:checked_in, check_in: Date.today - 1, check_out: Date.today + 2) }
    let!(:cancelled_booking)   { make_booking(:cancelled) }
    let!(:checked_out_booking) { make_booking(:checked_out, check_in: Date.today - 5, check_out: Date.today - 1) }

    it 'includes pending bookings' do
      expect(described_class.active).to include(pending_booking)
    end

    it 'includes confirmed bookings' do
      expect(described_class.active).to include(confirmed_booking)
    end

    it 'includes checked_in bookings' do
      expect(described_class.active).to include(checked_in_booking)
    end

    it 'excludes cancelled bookings' do
      expect(described_class.active).not_to include(cancelled_booking)
    end

    it 'excludes checked_out bookings' do
      expect(described_class.active).not_to include(checked_out_booking)
    end
  end
end

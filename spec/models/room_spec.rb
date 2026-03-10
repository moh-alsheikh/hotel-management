# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Room, type: :model do
  # ---------------------------------------------------------------------------
  # Factory sanity
  # ---------------------------------------------------------------------------
  describe 'factory' do
    it 'produces a valid room' do
      expect(build(:room)).to be_valid
    end

    it 'produces a valid :double room' do
      expect(build(:room, :double)).to be_valid
    end

    it 'produces a valid :suite room' do
      expect(build(:room, :suite)).to be_valid
    end

    it 'produces a valid :deluxe room' do
      expect(build(:room, :deluxe)).to be_valid
    end
  end

  # ---------------------------------------------------------------------------
  # Associations
  # ---------------------------------------------------------------------------
  describe 'associations' do
    it { is_expected.to belong_to(:hotel) }
    it { is_expected.to have_many(:bookings).dependent(:restrict_with_error) }
  end

  # ---------------------------------------------------------------------------
  # Validations
  # ---------------------------------------------------------------------------
  describe 'validations' do
    it { is_expected.to validate_presence_of(:number) }
    it { is_expected.to validate_presence_of(:floor) }
    it { is_expected.to validate_presence_of(:room_type) }
    it { is_expected.to validate_presence_of(:capacity) }
    it { is_expected.to validate_presence_of(:price_per_night) }
    it { is_expected.to validate_presence_of(:status) }

    describe 'number uniqueness scoped to hotel' do
      let(:hotel_a) { create(:hotel) }
      let(:hotel_b) { create(:hotel) }

      it 'is invalid when the same number already exists within the same hotel' do
        create(:room, hotel: hotel_a, number: '101')
        duplicate = build(:room, hotel: hotel_a, number: '101')

        expect(duplicate).not_to be_valid
        expect(duplicate.errors[:number]).to include('already exists in this hotel')
      end

      it 'allows the same number to exist in different hotels' do
        create(:room, hotel: hotel_a, number: '101')
        room_in_other_hotel = build(:room, hotel: hotel_b, number: '101')

        expect(room_in_other_hotel).to be_valid
      end
    end

    describe 'capacity' do
      it 'is invalid when capacity is 0' do
        room = build(:room, capacity: 0)
        expect(room).not_to be_valid
        expect(room.errors[:capacity]).to be_present
      end

      it 'is invalid when capacity is negative' do
        room = build(:room, capacity: -1)
        expect(room).not_to be_valid
      end

      it 'is valid when capacity is a positive integer' do
        expect(build(:room, capacity: 1)).to be_valid
      end
    end

    describe 'price_per_night' do
      it 'is invalid when price is negative' do
        room = build(:room, price_per_night: -0.01)
        expect(room).not_to be_valid
        expect(room.errors[:price_per_night]).to be_present
      end

      it 'is valid when price is 0' do
        expect(build(:room, price_per_night: 0)).to be_valid
      end

      it 'is valid when price is a positive value' do
        expect(build(:room, price_per_night: 99.99)).to be_valid
      end
    end
  end

  # ---------------------------------------------------------------------------
  # Enums
  # ---------------------------------------------------------------------------
  describe 'status enum' do
    it 'recognises :available' do
      room = build(:room, status: :available)
      expect(room).to be_status_available
    end

    it 'recognises :occupied' do
      room = build(:room, status: :occupied)
      expect(room).to be_status_occupied
    end

    it 'recognises :cleaning' do
      room = build(:room, status: :cleaning)
      expect(room).to be_status_cleaning
    end

    it 'recognises :maintenance' do
      room = build(:room, status: :maintenance)
      expect(room).to be_status_maintenance
    end
  end

  describe 'room_type enum' do
    it 'recognises :single' do
      expect(build(:room, room_type: :single)).to be_room_type_single
    end

    it 'recognises :double' do
      expect(build(:room, :double)).to be_room_type_double
    end

    it 'recognises :suite' do
      expect(build(:room, :suite)).to be_room_type_suite
    end

    it 'recognises :deluxe' do
      expect(build(:room, :deluxe)).to be_room_type_deluxe
    end
  end

  # ---------------------------------------------------------------------------
  # Scopes
  # ---------------------------------------------------------------------------
  describe '.available_for' do
    let(:hotel)      { create(:hotel) }
    let(:check_in)   { Date.today + 5 }
    let(:check_out)  { Date.today + 8 }

    let!(:room_a) { create(:room, hotel: hotel) }
    let!(:room_b) { create(:room, hotel: hotel) }

    context 'when a room has a confirmed booking that overlaps the requested window' do
      before do
        create(:booking,
               hotel:      hotel,
               room:       room_a,
               status:     :confirmed,
               check_in:   check_in - 1,
               check_out:  check_out + 1)
      end

      it 'excludes the room with the overlapping confirmed booking' do
        result = described_class.available_for(check_in, check_out)
        expect(result).not_to include(room_a)
      end

      it 'includes rooms that have no overlapping bookings' do
        result = described_class.available_for(check_in, check_out)
        expect(result).to include(room_b)
      end
    end

    context 'when a room has a checked_in booking that overlaps the requested window' do
      before do
        create(:booking,
               hotel:      hotel,
               room:       room_a,
               status:     :checked_in,
               check_in:   check_in,
               check_out:  check_out)
      end

      it 'excludes the room with the overlapping checked_in booking' do
        result = described_class.available_for(check_in, check_out)
        expect(result).not_to include(room_a)
      end
    end

    context 'when a room has a cancelled booking in the same period' do
      before do
        create(:booking,
               hotel:      hotel,
               room:       room_a,
               status:     :cancelled,
               check_in:   check_in,
               check_out:  check_out)
      end

      it 'includes the room because cancelled bookings do not block availability' do
        result = described_class.available_for(check_in, check_out)
        expect(result).to include(room_a)
      end
    end

    context 'when a booking for the room ends exactly when the requested window starts' do
      before do
        # check_out == requested check_in — adjacent, not overlapping
        create(:booking,
               hotel:      hotel,
               room:       room_a,
               status:     :confirmed,
               check_in:   check_in - 3,
               check_out:  check_in)
      end

      it 'includes the room because the bookings are adjacent and do not overlap' do
        result = described_class.available_for(check_in, check_out)
        expect(result).to include(room_a)
      end
    end
  end

  # ---------------------------------------------------------------------------
  # Instance methods
  # ---------------------------------------------------------------------------
  describe '#display_name' do
    it 'returns "Room <number> (<humanised type>)"' do
      room = build(:room, number: '205', room_type: :double)
      expect(room.display_name).to eq('Room 205 (Double)')
    end

    it 'humanises the room type correctly for suites' do
      room = build(:room, :suite, number: '301')
      expect(room.display_name).to eq('Room 301 (Suite)')
    end
  end
end

# frozen_string_literal: true

require 'rails_helper'

RSpec.describe AvailabilityQuery do
  let(:hotel)      { create(:hotel) }
  let(:check_in)   { Date.today + 5 }
  let(:check_out)  { Date.today + 8 }

  subject(:result) { described_class.call(hotel: hotel, check_in: check_in, check_out: check_out) }

  describe '.call' do
    context 'when there are no bookings' do
      let!(:room1) { create(:room, :single, hotel: hotel) }
      let!(:room2) { create(:room, :double, hotel: hotel) }

      it 'returns all non-maintenance rooms for the hotel' do
        expect(result).to include(room1, room2)
      end
    end

    context 'when a room has an overlapping confirmed booking' do
      let!(:available_room) { create(:room, :single, hotel: hotel) }
      let!(:occupied_room)  { create(:room, :double, hotel: hotel) }
      let(:guest)           { create(:guest) }

      before do
        create(:booking,
               hotel:     hotel,
               room:      occupied_room,
               guest:     guest,
               status:    :confirmed,
               check_in:  check_in,
               check_out: check_out)
      end

      it 'excludes the occupied room' do
        expect(result).not_to include(occupied_room)
      end

      it 'includes the available room' do
        expect(result).to include(available_room)
      end
    end

    context 'when a room has an overlapping pending booking' do
      let!(:room)  { create(:room, :double, hotel: hotel) }
      let(:guest)  { create(:guest) }

      before do
        create(:booking,
               hotel:     hotel,
               room:      room,
               guest:     guest,
               status:    :pending,
               check_in:  check_in,
               check_out: check_out)
      end

      it 'excludes rooms with pending bookings' do
        expect(result).not_to include(room)
      end
    end

    context 'when a room has an overlapping checked_in booking' do
      let!(:room)  { create(:room, :double, hotel: hotel) }
      let(:guest)  { create(:guest) }

      before do
        create(:booking,
               hotel:     hotel,
               room:      room,
               guest:     guest,
               status:    :checked_in,
               check_in:  check_in,
               check_out: check_out)
      end

      it 'excludes rooms with checked_in bookings' do
        expect(result).not_to include(room)
      end
    end

    context 'when a room has a cancelled booking for the same period' do
      let!(:room)  { create(:room, :double, hotel: hotel) }
      let(:guest)  { create(:guest) }

      before do
        create(:booking,
               hotel:     hotel,
               room:      room,
               guest:     guest,
               status:    :cancelled,
               check_in:  check_in,
               check_out: check_out)
      end

      it 'includes the room (cancelled does not block availability)' do
        expect(result).to include(room)
      end
    end

    context 'when a booking ends on the requested check-in date (same-day turnover)' do
      let!(:room)  { create(:room, :double, hotel: hotel) }
      let(:guest)  { create(:guest) }

      before do
        create(:booking,
               hotel:     hotel,
               room:      room,
               guest:     guest,
               status:    :confirmed,
               check_in:  check_in - 3,
               check_out: check_in)
      end

      it 'includes the room (same-day turnover is allowed)' do
        expect(result).to include(room)
      end
    end

    context 'when all rooms are booked' do
      let!(:room)  { create(:room, :double, hotel: hotel) }
      let(:guest)  { create(:guest) }

      before do
        create(:booking,
               hotel:     hotel,
               room:      room,
               guest:     guest,
               status:    :confirmed,
               check_in:  check_in,
               check_out: check_out)
      end

      it 'returns an empty relation' do
        expect(result).to be_empty
      end
    end

    context 'with room_type filter' do
      let!(:single_room) { create(:room, :single, hotel: hotel) }
      let!(:suite_room)  { create(:room, :suite,  hotel: hotel) }

      subject(:result) do
        described_class.call(
          hotel:     hotel,
          check_in:  check_in,
          check_out: check_out,
          room_type: 'suite'
        )
      end

      it 'returns only rooms of the requested type' do
        expect(result).to include(suite_room)
        expect(result).not_to include(single_room)
      end
    end

    context 'when hotel has rooms in maintenance' do
      let!(:available_room)    { create(:room, :double, hotel: hotel) }
      let!(:maintenance_room)  { create(:room, :single, hotel: hotel, status: :maintenance) }

      it 'excludes maintenance rooms' do
        expect(result).not_to include(maintenance_room)
      end

      it 'includes available rooms' do
        expect(result).to include(available_room)
      end
    end

    context 'when rooms belong to a different hotel' do
      let(:other_hotel)     { create(:hotel) }
      let!(:own_room)       { create(:room, :double, hotel: hotel) }
      let!(:other_room)     { create(:room, :double, hotel: other_hotel) }

      it 'does not return rooms from other hotels' do
        expect(result).not_to include(other_room)
      end
    end

    it 'returns an ActiveRecord::Relation (not an array)' do
      expect(result).to be_a(ActiveRecord::Relation)
    end
  end
end

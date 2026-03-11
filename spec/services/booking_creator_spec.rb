# frozen_string_literal: true

require 'rails_helper'

RSpec.describe BookingCreator do
  let(:hotel)      { create(:hotel) }
  let(:room)       { create(:room, :double, hotel: hotel, price_per_night: 200.00) }
  let(:guest)      { create(:guest) }
  let(:user)       { create(:user, :receptionist, hotel: hotel) }

  let(:check_in)   { Date.today + 5 }
  let(:check_out)  { Date.today + 8 }

  let(:valid_params) do
    ActionController::Parameters.new(
      room_id:          room.id,
      guest_id:         guest.id,
      check_in:         check_in.to_s,
      check_out:        check_out.to_s,
      guests_count:     2,
      special_requests: 'Late check-in'
    ).permit!
  end

  subject(:result) do
    described_class.call(params: valid_params, hotel: hotel, current_user: user)
  end

  describe '.call' do
    context 'with valid params' do
      it 'returns success: true' do
        expect(result[:success]).to be true
      end

      it 'persists a new booking' do
        expect { result }.to change(Booking, :count).by(1)
      end

      it 'sets the booking status to confirmed' do
        expect(result[:booking].status).to eq('confirmed')
      end

      it 'associates the booking with the hotel' do
        expect(result[:booking].hotel).to eq(hotel)
      end

      it 'calculates total_price correctly' do
        nights = (check_out - check_in).to_i
        expect(result[:booking].total_price).to eq(room.price_per_night * nights)
      end

      it 'enqueues BookingConfirmationJob' do
        expect { result }.to have_enqueued_job(BookingConfirmationJob)
      end
    end

    context 'with invalid params (check_out before check_in)' do
      let(:valid_params) do
        ActionController::Parameters.new(
          room_id:      room.id,
          guest_id:     guest.id,
          check_in:     (Date.today + 8).to_s,
          check_out:    (Date.today + 5).to_s,
          guests_count: 2
        ).permit!
      end

      it 'returns success: false' do
        expect(result[:success]).to be false
      end

      it 'does not persist a booking' do
        expect { result }.not_to change(Booking, :count)
      end

      it 'populates booking errors' do
        expect(result[:booking].errors).not_to be_empty
      end

      it 'does not enqueue a confirmation job' do
        expect { result }.not_to have_enqueued_job(BookingConfirmationJob)
      end
    end

    context 'when guests_count exceeds room capacity' do
      let(:valid_params) do
        ActionController::Parameters.new(
          room_id:      room.id,
          guest_id:     guest.id,
          check_in:     check_in.to_s,
          check_out:    check_out.to_s,
          guests_count: 10
        ).permit!
      end

      it 'returns success: false' do
        expect(result[:success]).to be false
      end

      it 'adds an error on guests_count' do
        expect(result[:booking].errors[:guests_count]).to be_present
      end
    end

    context 'when the room is already booked for the period' do
      before do
        create(:booking,
               hotel:     hotel,
               room:      room,
               guest:     guest,
               status:    :confirmed,
               check_in:  check_in,
               check_out: check_out)
      end

      it 'returns success: false' do
        expect(result[:success]).to be false
      end

      it 'adds an error on room' do
        expect(result[:booking].errors[:room]).to be_present
      end
    end

    context 'when the stay violates min_stay_nights' do
      let(:hotel)     { create(:hotel, min_stay_nights: 5) }
      let(:check_out) { check_in + 2 }

      it 'returns success: false' do
        expect(result[:success]).to be false
      end

      it 'adds an error on check_out' do
        expect(result[:booking].errors[:check_out]).to be_present
      end
    end

    context 'when the stay is longer than 7 nights' do
      let(:check_out) { check_in + 9 }

      it 'sets deposit_required to true' do
        expect(result[:booking].deposit_required).to be true
      end

      it 'sets deposit_amount to 50% of total_price' do
        booking = result[:booking]
        expected = booking.total_price * 0.5
        expect(booking.deposit_amount).to eq(expected)
      end
    end

    context 'when the stay is exactly 7 nights' do
      let(:check_out) { check_in + 7 }

      it 'does not require a deposit' do
        expect(result[:booking].deposit_required).to be false
      end

      it 'leaves deposit_amount nil' do
        expect(result[:booking].deposit_amount).to be_nil
      end
    end
  end
end

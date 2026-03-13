# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Bookings', type: :request do
  let(:hotel)       { create(:hotel) }
  let(:room)        { create(:room, :double, hotel: hotel, price_per_night: 200.00) }
  let(:guest)       { create(:guest) }

  # ---------------------------------------------------------------------------
  # GET /bookings
  # ---------------------------------------------------------------------------
  describe 'GET /bookings' do
    context 'when the user is an admin' do
      let(:user) { create(:user, :admin, hotel: hotel) }

      before { sign_in user }

      it 'returns HTTP 200' do
        get bookings_path
        expect(response).to have_http_status(:ok)
      end
    end

    context 'when the user is a receptionist' do
      let(:user) { create(:user, :receptionist, hotel: hotel) }

      before { sign_in user }

      it 'returns HTTP 200' do
        get bookings_path
        expect(response).to have_http_status(:ok)
      end
    end

    context 'when the user is not authenticated' do
      it 'redirects to the sign-in page' do
        get bookings_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end

  # ---------------------------------------------------------------------------
  # POST /bookings
  # ---------------------------------------------------------------------------
  describe 'POST /bookings' do
    let(:user) { create(:user, :receptionist, hotel: hotel) }

    let(:valid_params) do
      {
        booking: {
          room_id:          room.id,
          guest_id:         guest.id,
          check_in:         (Date.today + 5).to_s,
          check_out:        (Date.today + 8).to_s,
          guests_count:     2,
          special_requests: 'Late check-in please'
        }
      }
    end

    before { sign_in user }

    context 'with valid params' do
      it 'creates a new booking' do
        expect {
          post bookings_path, params: valid_params
        }.to change(Booking, :count).by(1)
      end

      it 'sets the booking status to confirmed' do
        post bookings_path, params: valid_params
        expect(Booking.last.status).to eq('confirmed')
      end

      it 'redirects to the new booking' do
        post bookings_path, params: valid_params
        expect(response).to redirect_to(booking_path(Booking.last))
      end

      it 'includes the guest name in the flash notice' do
        post bookings_path, params: valid_params
        expect(flash[:notice]).to include(guest.full_name)
      end
    end

    context 'with invalid params (check_out before check_in)' do
      let(:invalid_params) do
        {
          booking: {
            room_id:      room.id,
            guest_id:     guest.id,
            check_in:     (Date.today + 8).to_s,
            check_out:    (Date.today + 5).to_s,
            guests_count: 1
          }
        }
      end

      it 'does not create a booking' do
        expect {
          post bookings_path, params: invalid_params
        }.not_to change(Booking, :count)
      end

      it 'returns HTTP 422 Unprocessable Entity' do
        post bookings_path, params: invalid_params
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end

  # ---------------------------------------------------------------------------
  # PATCH /bookings/:id/check_in
  # ---------------------------------------------------------------------------
  describe 'PATCH /bookings/:id/check_in' do
    let(:user)    { create(:user, :receptionist, hotel: hotel) }
    let(:booking) do
      create(:booking,
             hotel:     hotel,
             room:      room,
             guest:     guest,
             status:    :confirmed,
             check_in:  Date.today,
             check_out: Date.today + 3)
    end

    before { sign_in user }

    it 'transitions the booking status to checked_in' do
      patch check_in_booking_path(booking)
      expect(booking.reload.status).to eq('checked_in')
    end

    it 'sets the room status to occupied' do
      patch check_in_booking_path(booking)
      expect(room.reload.status).to eq('occupied')
    end

    it 'redirects to the booking' do
      patch check_in_booking_path(booking)
      expect(response).to redirect_to(booking_path(booking))
    end

    context 'when the booking is not in confirmed status' do
      before { booking.update_columns(status: 'pending') }

      it 'does not change the booking status' do
        patch check_in_booking_path(booking)
        expect(booking.reload.status).to eq('pending')
      end

      it 'sets a flash alert' do
        patch check_in_booking_path(booking)
        expect(flash[:alert]).to be_present
      end
    end
  end

  # ---------------------------------------------------------------------------
  # PATCH /bookings/:id/check_out
  # ---------------------------------------------------------------------------
  describe 'PATCH /bookings/:id/check_out' do
    let(:user) { create(:user, :receptionist, hotel: hotel) }
    let(:occupied_room) { create(:room, hotel: hotel, status: :occupied, price_per_night: 150.00) }
    let(:booking) do
      create(:booking,
             hotel:     hotel,
             room:      occupied_room,
             guest:     guest,
             status:    :checked_in,
             check_in:  Date.today - 2,
             check_out: Date.today)
    end

    before { sign_in user }

    it 'transitions the booking status to checked_out' do
      patch check_out_booking_path(booking)
      expect(booking.reload.status).to eq('checked_out')
    end

    it 'sets the room status to cleaning' do
      patch check_out_booking_path(booking)
      expect(occupied_room.reload.status).to eq('cleaning')
    end

    it 'redirects to the booking' do
      patch check_out_booking_path(booking)
      expect(response).to redirect_to(booking_path(booking))
    end

    it 'enqueues a checkout_confirmation email to the guest' do
      expect {
        patch check_out_booking_path(booking)
      }.to have_enqueued_mail(BookingMailer, :checkout_confirmation)
    end

    it 'enqueues the checkout_confirmation email with the correct booking' do
      expect {
        patch check_out_booking_path(booking)
      }.to have_enqueued_mail(BookingMailer, :checkout_confirmation).with(booking)
    end

    context 'when the booking is not in checked_in status' do
      before { booking.update_columns(status: 'confirmed') }

      it 'does not change the booking status' do
        patch check_out_booking_path(booking)
        expect(booking.reload.status).to eq('confirmed')
      end

      it 'sets a flash alert' do
        patch check_out_booking_path(booking)
        expect(flash[:alert]).to be_present
      end

      it 'does not enqueue a checkout_confirmation email' do
        expect {
          patch check_out_booking_path(booking)
        }.not_to have_enqueued_mail(BookingMailer, :checkout_confirmation)
      end
    end
  end

  # ---------------------------------------------------------------------------
  # PATCH /bookings/:id/cancel
  # ---------------------------------------------------------------------------
  describe 'PATCH /bookings/:id/cancel' do
    let(:user) { create(:user, :receptionist, hotel: hotel) }
    let(:booking) do
      create(:booking,
             hotel:     hotel,
             room:      room,
             guest:     guest,
             status:    :confirmed,
             check_in:  Date.today + 5,
             check_out: Date.today + 8)
    end

    before { sign_in user }

    it 'transitions the booking status to cancelled' do
      patch cancel_booking_path(booking), params: { cancellation_reason: 'Guest requested cancellation' }
      expect(booking.reload.status).to eq('cancelled')
    end

    it 'redirects to the booking with a notice' do
      patch cancel_booking_path(booking), params: { cancellation_reason: 'Guest requested cancellation' }
      expect(response).to redirect_to(booking_path(booking))
      expect(flash[:notice]).to eq('Booking has been cancelled.')
    end

    context 'when the room is occupied at the time of cancellation' do
      let(:occupied_room) { create(:room, hotel: hotel, status: :occupied, price_per_night: 150.00) }
      let(:occupied_booking) do
        create(:booking,
               hotel:     hotel,
               room:      occupied_room,
               guest:     guest,
               status:    :confirmed,
               check_in:  Date.today + 1,
               check_out: Date.today + 4)
      end

      before do
        # Manually set room to occupied to simulate the scenario
        occupied_room.update_columns(status: 'occupied')
        occupied_booking.update_columns(status: 'confirmed')
      end

      it 'sets the room back to available when the room was occupied' do
        patch cancel_booking_path(occupied_booking), params: { cancellation_reason: 'Guest requested cancellation' }
        expect(occupied_room.reload.status).to eq('available')
      end
    end
  end
end

# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Payments', type: :request do
  let(:hotel)   { create(:hotel) }
  let(:room)    { create(:room, hotel: hotel, price_per_night: 200.00) }
  let(:guest)   { create(:guest) }
  let(:booking) do
    create(:booking,
           hotel:      hotel,
           room:       room,
           guest:      guest,
           check_in:   Date.today + 1,
           check_out:  Date.today + 4)
  end

  # ---------------------------------------------------------------------------
  # POST /bookings/:booking_id/payments
  # ---------------------------------------------------------------------------
  describe 'POST /bookings/:booking_id/payments' do
    let(:valid_params) do
      {
        payment: {
          amount:         150.00,
          payment_method: 'cash',
          payment_date:   Time.current.iso8601,
          status:         'completed',
          notes:          'Front desk cash payment'
        }
      }
    end

    context 'when the user is a receptionist' do
      let(:user) { create(:user, :receptionist, hotel: hotel) }

      before { sign_in user }

      it 'creates a payment and redirects to the booking' do
        expect {
          post booking_payments_path(booking), params: valid_params
        }.to change(Payment, :count).by(1)

        expect(response).to redirect_to(booking_path(booking))
      end

      it 'records the current user as received_by' do
        post booking_payments_path(booking), params: valid_params
        expect(Payment.last.received_by).to eq(user)
      end

      it 'accepts Turbo Stream format and returns a turbo stream response' do
        post booking_payments_path(booking),
             params: valid_params,
             headers: { 'Accept' => 'text/vnd.turbo-stream.html' }

        expect(response).to have_http_status(:ok)
        expect(response.media_type).to eq('text/vnd.turbo-stream.html')
      end

      context 'when payment amount exceeds outstanding balance (overpayment)' do
        before { booking.update_column(:total_amount, 100.00) }

        let(:overpayment_params) do
          { payment: { amount: 999.00, payment_method: 'cash', status: 'completed' } }
        end

        it 'still saves the payment (overpayments are allowed with a warning)' do
          expect {
            post booking_payments_path(booking), params: overpayment_params
          }.to change(Payment, :count).by(1)
        end
      end

      context 'with invalid params (missing amount)' do
        let(:bad_params) do
          { payment: { amount: nil, payment_method: 'cash', status: 'completed' } }
        end

        it 'does not create a payment' do
          expect {
            post booking_payments_path(booking), params: bad_params
          }.not_to change(Payment, :count)
        end

        it 'redirects back to the booking with an alert' do
          post booking_payments_path(booking), params: bad_params
          expect(response).to redirect_to(booking_path(booking))
        end
      end

      context 'with invalid params (zero amount)' do
        let(:zero_params) do
          { payment: { amount: 0, payment_method: 'cash', status: 'completed' } }
        end

        it 'does not create a payment' do
          expect {
            post booking_payments_path(booking), params: zero_params
          }.not_to change(Payment, :count)
        end
      end
    end

    context 'when the user is a manager' do
      let(:user) { create(:user, :manager, hotel: hotel) }

      before { sign_in user }

      it 'creates a payment successfully' do
        expect {
          post booking_payments_path(booking), params: valid_params
        }.to change(Payment, :count).by(1)
      end
    end

    context 'when the user is an admin' do
      let(:user) { create(:user, :admin, hotel: hotel) }

      before { sign_in user }

      it 'creates a payment successfully' do
        expect {
          post booking_payments_path(booking), params: valid_params
        }.to change(Payment, :count).by(1)
      end
    end

    context 'when the user is housekeeping (not authorized)' do
      let(:user) { create(:user, :housekeeping, hotel: hotel) }

      before { sign_in user }

      it 'redirects back (not authorized)' do
        post booking_payments_path(booking), params: valid_params
        expect(response).to redirect_to(root_path)
      end

      it 'does not create a payment' do
        expect {
          post booking_payments_path(booking), params: valid_params
        }.not_to change(Payment, :count)
      end
    end

    context 'when not authenticated' do
      it 'redirects to the sign-in page' do
        post booking_payments_path(booking), params: valid_params
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end

  # ---------------------------------------------------------------------------
  # GET /payments/daily_report
  # ---------------------------------------------------------------------------
  describe 'GET /payments/daily_report' do
    context 'when the user is an admin' do
      let(:user) { create(:user, :admin, hotel: hotel) }

      before { sign_in user }

      it 'returns HTTP 200' do
        get payments_daily_report_path
        expect(response).to have_http_status(:ok)
      end

      it 'filters by a given date param' do
        date = Date.today - 1
        get payments_daily_report_path, params: { date: date.to_s }
        expect(response).to have_http_status(:ok)
      end
    end

    context 'when the user is a manager' do
      let(:user) { create(:user, :manager, hotel: hotel) }

      before { sign_in user }

      it 'returns HTTP 200' do
        get payments_daily_report_path
        expect(response).to have_http_status(:ok)
      end
    end

    context 'when the user is a receptionist (not authorized for daily report)' do
      let(:user) { create(:user, :receptionist, hotel: hotel) }

      before { sign_in user }

      it 'redirects back (not authorized)' do
        get payments_daily_report_path
        expect(response).to redirect_to(root_path)
      end
    end

    context 'when not authenticated' do
      it 'redirects to the sign-in page' do
        get payments_daily_report_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end
end

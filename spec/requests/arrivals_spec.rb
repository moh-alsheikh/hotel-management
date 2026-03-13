# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Arrivals', type: :request do
  let(:hotel) { create(:hotel) }

  # ---------------------------------------------------------------------------
  # GET /arrivals
  # ---------------------------------------------------------------------------
  describe 'GET /arrivals' do
    context 'when the user is not authenticated' do
      it 'redirects to the sign-in page' do
        get arrivals_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context 'when the user is an admin' do
      let(:user) { create(:user, :admin, hotel: hotel) }

      before { sign_in user }

      it 'returns HTTP 200' do
        get arrivals_path
        expect(response).to have_http_status(:ok)
      end
    end

    context 'when the user is a manager' do
      let(:user) { create(:user, :manager, hotel: hotel) }

      before { sign_in user }

      it 'returns HTTP 200' do
        get arrivals_path
        expect(response).to have_http_status(:ok)
      end
    end

    context 'when the user is a receptionist' do
      let(:user) { create(:user, :receptionist, hotel: hotel) }

      before { sign_in user }

      it 'returns HTTP 200' do
        get arrivals_path
        expect(response).to have_http_status(:ok)
      end

      it 'only shows confirmed bookings with check-in within the next 7 days' do
        room_a = create(:room, hotel: hotel)
        room_b = create(:room, hotel: hotel)
        room_c = create(:room, hotel: hotel)

        arriving_soon = create(:booking,
                               hotel:     hotel,
                               room:      room_a,
                               status:    :confirmed,
                               check_in:  Date.today + 2,
                               check_out: Date.today + 5)
        already_checked_in = create(:booking,
                                    hotel:     hotel,
                                    room:      room_b,
                                    status:    :checked_in,
                                    check_in:  Date.today,
                                    check_out: Date.today + 3)
        far_future = create(:booking,
                            hotel:     hotel,
                            room:      room_c,
                            status:    :confirmed,
                            check_in:  Date.today + 30,
                            check_out: Date.today + 33)

        get arrivals_path

        expect(response.body).to include(arriving_soon.guest.full_name)
        expect(response.body).not_to include(already_checked_in.guest.full_name)
        expect(response.body).not_to include(far_future.guest.full_name)
      end
    end

    context 'when the user is housekeeping' do
      let(:user) { create(:user, :housekeeping, hotel: hotel) }

      before { sign_in user }

      it 'redirects (Pundit NotAuthorizedError)' do
        get arrivals_path
        expect(response).to have_http_status(:redirect)
      end

      it 'does not return HTTP 200' do
        get arrivals_path
        expect(response).not_to have_http_status(:ok)
      end
    end

    context 'when the user has the guest role' do
      let(:user) { create(:user, :guest_role, hotel: hotel) }

      before { sign_in user }

      it 'redirects (Pundit NotAuthorizedError)' do
        get arrivals_path
        expect(response).to have_http_status(:redirect)
      end

      it 'does not return HTTP 200' do
        get arrivals_path
        expect(response).not_to have_http_status(:ok)
      end
    end
  end
end

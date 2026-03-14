# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Availability', type: :request do
  let(:hotel)  { create(:hotel) }
  let(:user)   { create(:user, :receptionist, hotel: hotel) }
  let(:room)   { create(:room, :double, hotel: hotel) }

  let(:params) do
    {
      check_in:  (Date.today + 5).to_s,
      check_out: (Date.today + 8).to_s
    }
  end

  describe 'GET /availability' do
    context 'when authenticated' do
      before { sign_in user }

      it 'returns HTTP 200' do
        get availability_path, params: params
        expect(response).to have_http_status(:ok)
      end

      context 'with available rooms' do
        before { room }

        it 'lists available rooms on the page' do
          get availability_path, params: params
          expect(response.body).to include(room.number)
        end
      end

      context 'when the room is booked for the requested period' do
        let(:guest) { create(:guest) }

        before do
          create(:booking,
                 hotel:     hotel,
                 room:      room,
                 guest:     guest,
                 status:    :confirmed,
                 check_in:  Date.today + 5,
                 check_out: Date.today + 8)
        end

        it 'does not show the occupied room' do
          get availability_path, params: params
          expect(response.body).not_to include(room.number)
        end
      end

      context 'with room_type filter' do
        let!(:double_room) { create(:room, :double, hotel: hotel) }
        let!(:suite_room)  { create(:room, :suite,  hotel: hotel) }

        it 'returns only rooms of the requested type' do
          get availability_path, params: params.merge(room_type: 'suite')
          expect(response.body).to include(suite_room.number)
          expect(response.body).not_to include(double_room.number)
        end
      end

      context 'with a Turbo Frame request' do
        it 'responds successfully' do
          get availability_path,
              params:  params,
              headers: { 'Turbo-Frame' => 'availability_results' }
          expect(response).to have_http_status(:ok)
        end
      end
    end

    context 'when not authenticated' do
      it 'redirects to the sign-in page' do
        get availability_path, params: params
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context 'when the user is housekeeping (authorized for availability)' do
      let(:user) { create(:user, :housekeeping, hotel: hotel) }

      before { sign_in user }

      it 'returns HTTP 200' do
        get availability_path, params: params
        expect(response).to have_http_status(:ok)
      end
    end
  end
end

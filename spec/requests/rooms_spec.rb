# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Rooms', type: :request do
  let(:hotel) { create(:hotel) }

  # ---------------------------------------------------------------------------
  # GET /rooms
  # ---------------------------------------------------------------------------
  describe 'GET /rooms' do
    context 'when the user is not authenticated' do
      it 'redirects to the sign-in page' do
        get rooms_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context 'when the user is an admin' do
      let(:user) { create(:user, :admin, hotel: hotel) }

      before { sign_in user }

      it 'returns HTTP 200' do
        get rooms_path
        expect(response).to have_http_status(:ok)
      end
    end

    context 'when the user is a receptionist' do
      let(:user) { create(:user, :receptionist, hotel: hotel) }

      before { sign_in user }

      it 'returns HTTP 200' do
        get rooms_path
        expect(response).to have_http_status(:ok)
      end
    end

    context 'when the user is housekeeping' do
      let(:user) { create(:user, :housekeeping, hotel: hotel) }

      before { sign_in user }

      it 'returns HTTP 200' do
        get rooms_path
        expect(response).to have_http_status(:ok)
      end
    end
  end

  # ---------------------------------------------------------------------------
  # GET /rooms/grid
  # ---------------------------------------------------------------------------
  describe 'GET /rooms/grid' do
    context 'when the user is an admin' do
      let(:user) { create(:user, :admin, hotel: hotel) }

      before do
        create_list(:room, 3, hotel: hotel)
        sign_in user
      end

      it 'returns HTTP 200' do
        get grid_rooms_path
        expect(response).to have_http_status(:ok)
      end
    end

    context 'when the user is housekeeping' do
      let(:user) { create(:user, :housekeeping, hotel: hotel) }

      before { sign_in user }

      it 'returns HTTP 200' do
        get grid_rooms_path
        expect(response).to have_http_status(:ok)
      end
    end
  end

  # ---------------------------------------------------------------------------
  # POST /rooms
  # ---------------------------------------------------------------------------
  describe 'POST /rooms' do
    let(:valid_params) do
      {
        room: {
          number:          '999',
          floor:           9,
          room_type:       'single',
          capacity:        2,
          price_per_night: 120.00,
          status:          'available'
        }
      }
    end

    context 'when the user is an admin' do
      let(:user) { create(:user, :admin, hotel: hotel) }

      before { sign_in user }

      it 'creates a new room and redirects' do
        expect {
          post rooms_path, params: valid_params
        }.to change(Room, :count).by(1)

        expect(response).to redirect_to(rooms_path)
      end
    end

    context 'when the user is a receptionist' do
      let(:user) { create(:user, :receptionist, hotel: hotel) }

      before { sign_in user }

      it 'is redirected back (Pundit NotAuthorizedError)' do
        post rooms_path, params: valid_params
        # ApplicationController rescues Pundit::NotAuthorizedError with redirect_back
        expect(response).to have_http_status(:redirect)
      end

      it 'does not create a room' do
        expect {
          post rooms_path, params: valid_params
        }.not_to change(Room, :count)
      end
    end
  end

  # ---------------------------------------------------------------------------
  # PATCH /rooms/:id/update_status
  # ---------------------------------------------------------------------------
  describe 'PATCH /rooms/:id/update_status' do
    let(:room) { create(:room, hotel: hotel, status: :available) }

    context 'when the user is housekeeping' do
      let(:user) { create(:user, :housekeeping, hotel: hotel) }

      before { sign_in user }

      it 'updates the room status and redirects' do
        patch update_status_room_path(room), params: { status: 'cleaning' }

        expect(response).to redirect_to(rooms_path)
        expect(room.reload.status).to eq('cleaning')
      end

      it 'redirects with an alert when attempting to update an occupied room' do
        room.update!(status: :occupied)
        patch update_status_room_path(room), params: { status: 'cleaning' }

        expect(response).to redirect_to(rooms_path)
        expect(flash[:alert]).to include('Occupied rooms cannot be updated by housekeeping')
      end

      it 'does not change the status of an occupied room' do
        room.update!(status: :occupied)
        expect {
          patch update_status_room_path(room), params: { status: 'cleaning' }
        }.not_to change { room.reload.status }
      end

      it 'redirects with an alert when trying to set status to occupied' do
        patch update_status_room_path(room), params: { status: 'occupied' }

        expect(response).to redirect_to(rooms_path)
        expect(flash[:alert]).to include('Room status cannot be set to occupied manually')
      end

      it 'does not change the status when housekeeping tries to set occupied' do
        expect {
          patch update_status_room_path(room), params: { status: 'occupied' }
        }.not_to change { room.reload.status }
      end
    end

    context 'when the user is a receptionist' do
      let(:user) { create(:user, :receptionist, hotel: hotel) }

      before { sign_in user }

      it 'updates the room status successfully' do
        patch update_status_room_path(room), params: { status: 'maintenance' }

        expect(response).to redirect_to(rooms_path)
        expect(room.reload.status).to eq('maintenance')
      end

      it 'is blocked from setting status to occupied' do
        patch update_status_room_path(room), params: { status: 'occupied' }

        expect(response).to redirect_to(rooms_path)
        expect(flash[:alert]).to include('Room status cannot be set to occupied manually')
      end

      it 'does not change the status when trying to set occupied' do
        expect {
          patch update_status_room_path(room), params: { status: 'occupied' }
        }.not_to change { room.reload.status }
      end
    end

    context 'when the user is a manager' do
      let(:user) { create(:user, :manager, hotel: hotel) }

      before { sign_in user }

      it 'is blocked from setting status to occupied' do
        patch update_status_room_path(room), params: { status: 'occupied' }

        expect(response).to redirect_to(rooms_path)
        expect(flash[:alert]).to include('Room status cannot be set to occupied manually')
      end

      it 'does not change the status when trying to set occupied' do
        expect {
          patch update_status_room_path(room), params: { status: 'occupied' }
        }.not_to change { room.reload.status }
      end
    end

    context 'when the user is an admin' do
      let(:user) { create(:user, :admin, hotel: hotel) }

      before { sign_in user }

      it 'is blocked from setting status to occupied' do
        patch update_status_room_path(room), params: { status: 'occupied' }

        expect(response).to redirect_to(rooms_path)
        expect(flash[:alert]).to include('Room status cannot be set to occupied manually')
      end

      it 'does not change the status when trying to set occupied' do
        expect {
          patch update_status_room_path(room), params: { status: 'occupied' }
        }.not_to change { room.reload.status }
      end
    end

    context 'when an invalid status is submitted' do
      let(:user) { create(:user, :admin, hotel: hotel) }

      before { sign_in user }

      it 'redirects with an alert and does not change the status' do
        original_status = room.status
        patch update_status_room_path(room), params: { status: 'nonexistent_status' }

        expect(response).to redirect_to(rooms_path)
        expect(room.reload.status).to eq(original_status)
      end
    end
  end
end

# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Guests', type: :request do
  let(:hotel) { create(:hotel) }

  # ---------------------------------------------------------------------------
  # GET /guests
  # ---------------------------------------------------------------------------
  describe 'GET /guests' do
    context 'when the user is an admin' do
      let(:user) { create(:user, :admin, hotel: hotel) }

      before { sign_in user }

      it 'returns HTTP 200' do
        get guests_path
        expect(response).to have_http_status(:ok)
      end
    end

    context 'when the user is a receptionist' do
      let(:user) { create(:user, :receptionist, hotel: hotel) }

      before { sign_in user }

      it 'returns HTTP 200' do
        get guests_path
        expect(response).to have_http_status(:ok)
      end
    end

    context 'when the user is not authenticated' do
      it 'redirects to the sign-in page' do
        get guests_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end

  # ---------------------------------------------------------------------------
  # GET /guests?q=search
  # ---------------------------------------------------------------------------
  describe 'GET /guests with search query' do
    let(:user) { create(:user, :admin, hotel: hotel) }

    let!(:alice) { create(:guest, first_name: 'Alice',   last_name: 'Nguyen', email: 'alice@test.com') }
    let!(:bob)   { create(:guest, first_name: 'Roberto', last_name: 'Garcia', email: 'roberto@test.com') }

    before { sign_in user }

    it 'returns 200 with the search parameter' do
      get guests_path, params: { q: 'alice' }
      expect(response).to have_http_status(:ok)
    end

    it 'includes matching guest results in the response body' do
      get guests_path, params: { q: 'alice' }
      expect(response.body).to include('Alice')
    end

    it 'excludes non-matching guests from the response body' do
      get guests_path, params: { q: 'alice' }
      expect(response.body).not_to include('Roberto')
    end

    it 'searches by last name' do
      get guests_path, params: { q: 'garcia' }
      expect(response.body).to include('Roberto')
      expect(response.body).not_to include('Alice')
    end

    it 'searches by email' do
      get guests_path, params: { q: 'alice@test' }
      expect(response.body).to include('Alice')
    end
  end

  # ---------------------------------------------------------------------------
  # POST /guests
  # ---------------------------------------------------------------------------
  describe 'POST /guests' do
    let(:user) { create(:user, :receptionist, hotel: hotel) }

    let(:valid_params) do
      {
        guest: {
          first_name: 'Maria',
          last_name:  'Santos',
          email:      'maria.santos@example.com',
          phone:      '+1-555-0100',
          id_type:    'passport',
          id_number:  'AB1234567'
        }
      }
    end

    before { sign_in user }

    context 'with valid params' do
      it 'creates a new guest' do
        expect {
          post guests_path, params: valid_params
        }.to change(Guest, :count).by(1)
      end

      it 'redirects to the new guest record' do
        post guests_path, params: valid_params
        expect(response).to redirect_to(guest_path(Guest.last))
      end

      it 'sets the full name in the flash notice' do
        post guests_path, params: valid_params
        expect(flash[:notice]).to include('Maria Santos')
      end
    end

    context 'with invalid params (missing required email)' do
      let(:invalid_params) do
        {
          guest: {
            first_name: 'No',
            last_name:  'Email',
            email:      ''
          }
        }
      end

      it 'does not create a guest' do
        expect {
          post guests_path, params: invalid_params
        }.not_to change(Guest, :count)
      end

      it 'returns HTTP 422 Unprocessable Entity' do
        post guests_path, params: invalid_params
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    context 'with invalid params (id_type set but id_number blank)' do
      let(:invalid_params) do
        {
          guest: {
            first_name: 'Jane',
            last_name:  'Doe',
            email:      'jane.doe@example.com',
            id_type:    'national_id',
            id_number:  ''
          }
        }
      end

      it 'does not create a guest' do
        expect {
          post guests_path, params: invalid_params
        }.not_to change(Guest, :count)
      end

      it 'returns HTTP 422 Unprocessable Entity' do
        post guests_path, params: invalid_params
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    context 'when the user is housekeeping' do
      let(:housekeeping_user) { create(:user, :housekeeping, hotel: hotel) }

      before { sign_in housekeeping_user }

      it 'is redirected back because housekeeping cannot create guests' do
        post guests_path, params: valid_params
        expect(response).to have_http_status(:redirect)
      end

      it 'does not create a guest' do
        expect {
          post guests_path, params: valid_params
        }.not_to change(Guest, :count)
      end
    end
  end
end

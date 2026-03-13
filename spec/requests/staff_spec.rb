# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Staff', type: :request do
  let(:hotel) { create(:hotel) }

  # The target staff member whose role an admin can edit.
  let!(:target_staff) { create(:user, :receptionist, hotel: hotel) }

  # ---------------------------------------------------------------------------
  # GET /staff — index
  # ---------------------------------------------------------------------------
  describe 'GET /staff' do
    context 'when the user is not authenticated' do
      it 'redirects to the sign-in page' do
        get staff_index_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context 'when the user is an admin' do
      let(:user) { create(:user, :admin, hotel: hotel) }

      before { sign_in user }

      it 'returns HTTP 200' do
        get staff_index_path
        expect(response).to have_http_status(:ok)
      end

      it 'includes the target staff member email in the response body' do
        get staff_index_path
        # Use email rather than name because ERB HTML-escapes apostrophes in names.
        expect(response.body).to include(target_staff.email)
      end
    end

    context 'when the user is a manager' do
      let(:user) { create(:user, :manager, hotel: hotel) }

      before { sign_in user }

      it 'redirects with a flash alert (Pundit not authorized)' do
        get staff_index_path
        expect(response).to have_http_status(:redirect)
        follow_redirect!
        expect(response.body).to include('not authorized')
      end
    end

    context 'when the user is a receptionist' do
      let(:user) { create(:user, :receptionist, hotel: hotel) }

      before { sign_in user }

      it 'redirects with a flash alert (Pundit not authorized)' do
        get staff_index_path
        expect(response).to have_http_status(:redirect)
        follow_redirect!
        expect(response.body).to include('not authorized')
      end
    end
  end

  # ---------------------------------------------------------------------------
  # GET /staff/new — new staff creation form
  # ---------------------------------------------------------------------------
  describe 'GET /staff/new' do
    context 'when the user is not authenticated' do
      it 'redirects to the sign-in page' do
        get new_staff_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context 'when the user is an admin' do
      let(:user) { create(:user, :admin, hotel: hotel) }

      before { sign_in user }

      it 'returns HTTP 200' do
        get new_staff_path
        expect(response).to have_http_status(:ok)
      end
    end

    context 'when the user is a manager' do
      let(:user) { create(:user, :manager, hotel: hotel) }

      before { sign_in user }

      it 'redirects with a flash alert (Pundit not authorized)' do
        get new_staff_path
        expect(response).to have_http_status(:redirect)
        follow_redirect!
        expect(response.body).to include('not authorized')
      end
    end

    context 'when the user is a receptionist' do
      let(:user) { create(:user, :receptionist, hotel: hotel) }

      before { sign_in user }

      it 'redirects with a flash alert (Pundit not authorized)' do
        get new_staff_path
        expect(response).to have_http_status(:redirect)
        follow_redirect!
        expect(response.body).to include('not authorized')
      end
    end

    context 'when the user is housekeeping' do
      let(:user) { create(:user, :housekeeping, hotel: hotel) }

      before { sign_in user }

      it 'redirects with a flash alert (Pundit not authorized)' do
        get new_staff_path
        expect(response).to have_http_status(:redirect)
        follow_redirect!
        expect(response.body).to include('not authorized')
      end
    end
  end

  # ---------------------------------------------------------------------------
  # POST /staff — create a new staff member
  # ---------------------------------------------------------------------------
  describe 'POST /staff' do
    let(:valid_params) do
      {
        user: {
          first_name:            'Jane',
          last_name:             'Doe',
          email:                 "jane.doe.#{SecureRandom.hex(4)}@example.com",
          password:              'Password123!',
          password_confirmation: 'Password123!',
          role:                  'receptionist',
          hotel_id:              hotel.id
        }
      }
    end

    context 'when the user is not authenticated' do
      it 'redirects to the sign-in page' do
        post staff_index_path, params: valid_params
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context 'when the user is an admin' do
      let(:user) { create(:user, :admin, hotel: hotel) }

      before { sign_in user }

      it 'creates a new staff member and redirects to the staff index' do
        expect {
          post staff_index_path, params: valid_params
        }.to change(User, :count).by(1)

        expect(response).to redirect_to(staff_index_path)
      end

      it 'persists the correct role for the new staff member' do
        post staff_index_path, params: valid_params
        created = User.find_by(email: valid_params[:user][:email])
        expect(created.role).to eq('receptionist')
      end

      it 'includes the staff member name in the flash notice' do
        post staff_index_path, params: valid_params
        expect(flash[:notice]).to include('Jane Doe')
      end

      it 'renders the form again (422) when params are invalid' do
        post staff_index_path, params: { user: { first_name: '', last_name: '', email: '', password: '' } }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    context 'when the user is a manager' do
      let(:user) { create(:user, :manager, hotel: hotel) }

      before { sign_in user }

      it 'does not create a new user' do
        expect {
          post staff_index_path, params: valid_params
        }.not_to change(User, :count)
      end

      it 'redirects with a flash alert (Pundit not authorized)' do
        post staff_index_path, params: valid_params
        expect(response).to have_http_status(:redirect)
        follow_redirect!
        expect(response.body).to include('not authorized')
      end
    end

    context 'when the user is a receptionist' do
      let(:user) { create(:user, :receptionist, hotel: hotel) }

      before { sign_in user }

      it 'does not create a new user' do
        expect {
          post staff_index_path, params: valid_params
        }.not_to change(User, :count)
      end

      it 'redirects with a flash alert (Pundit not authorized)' do
        post staff_index_path, params: valid_params
        expect(response).to have_http_status(:redirect)
        follow_redirect!
        expect(response.body).to include('not authorized')
      end
    end

    context 'when the user is housekeeping' do
      let(:user) { create(:user, :housekeeping, hotel: hotel) }

      before { sign_in user }

      it 'does not create a new user' do
        expect {
          post staff_index_path, params: valid_params
        }.not_to change(User, :count)
      end

      it 'redirects with a flash alert (Pundit not authorized)' do
        post staff_index_path, params: valid_params
        expect(response).to have_http_status(:redirect)
        follow_redirect!
        expect(response.body).to include('not authorized')
      end
    end
  end

  # ---------------------------------------------------------------------------
  # GET /staff/:id/edit — edit form
  # ---------------------------------------------------------------------------
  describe 'GET /staff/:id/edit' do
    context 'when the user is not authenticated' do
      it 'redirects to the sign-in page' do
        get edit_staff_path(target_staff)
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context 'when the user is an admin' do
      let(:user) { create(:user, :admin, hotel: hotel) }

      before { sign_in user }

      it 'returns HTTP 200' do
        get edit_staff_path(target_staff)
        expect(response).to have_http_status(:ok)
      end

      it 'shows the target staff member email in the response body' do
        get edit_staff_path(target_staff)
        expect(response.body).to include(target_staff.email)
      end
    end

    context 'when the user is a manager' do
      let(:user) { create(:user, :manager, hotel: hotel) }

      before { sign_in user }

      # The scope resolves to User.none for non-admins, so find raises
      # ActiveRecord::RecordNotFound before Pundit can authorize the action.
      it 'returns a non-success response (record not found in scope)' do
        get edit_staff_path(target_staff)
        expect(response).not_to have_http_status(:ok)
      end
    end

    context 'when the user is a receptionist' do
      let(:user) { create(:user, :receptionist, hotel: hotel) }

      before { sign_in user }

      it 'returns a non-success response (record not found in scope)' do
        get edit_staff_path(target_staff)
        expect(response).not_to have_http_status(:ok)
      end
    end
  end

  # ---------------------------------------------------------------------------
  # PATCH /staff/:id — update role
  # ---------------------------------------------------------------------------
  describe 'PATCH /staff/:id' do
    context 'when the user is not authenticated' do
      it 'redirects to the sign-in page' do
        patch staff_path(target_staff), params: { user: { role: 'housekeeping' } }
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context 'when the user is an admin' do
      let(:user) { create(:user, :admin, hotel: hotel) }

      before { sign_in user }

      it 'updates the role and redirects to the staff index' do
        patch staff_path(target_staff), params: { user: { role: 'housekeeping' } }
        expect(response).to redirect_to(staff_index_path)
      end

      it 'persists the role change in the database' do
        patch staff_path(target_staff), params: { user: { role: 'housekeeping' } }
        expect(target_staff.reload.role).to eq('housekeeping')
      end

      it 'includes the staff member name in the flash notice' do
        patch staff_path(target_staff), params: { user: { role: 'manager' } }
        expect(flash[:notice]).to include(target_staff.full_name)
      end

      it 'includes the new role in the flash notice' do
        patch staff_path(target_staff), params: { user: { role: 'manager' } }
        expect(flash[:notice]).to include('manager')
      end

      it 'can promote a staff member to manager role' do
        patch staff_path(target_staff), params: { user: { role: 'manager' } }
        expect(target_staff.reload.role).to eq('manager')
      end
    end

    context 'when the user is a manager' do
      let(:user) { create(:user, :manager, hotel: hotel) }

      before { sign_in user }

      it 'does not change the role' do
        expect {
          patch staff_path(target_staff), params: { user: { role: 'housekeeping' } }
        }.not_to change { target_staff.reload.role }
      end

      it 'returns a non-success response (record not found in scope)' do
        patch staff_path(target_staff), params: { user: { role: 'housekeeping' } }
        expect(response).not_to have_http_status(:ok)
      end
    end

    context 'when the user is a receptionist' do
      let(:user) { create(:user, :receptionist, hotel: hotel) }

      before { sign_in user }

      it 'does not change the role' do
        expect {
          patch staff_path(target_staff), params: { user: { role: 'housekeeping' } }
        }.not_to change { target_staff.reload.role }
      end

      it 'returns a non-success response (record not found in scope)' do
        patch staff_path(target_staff), params: { user: { role: 'housekeeping' } }
        expect(response).not_to have_http_status(:ok)
      end
    end
  end
end

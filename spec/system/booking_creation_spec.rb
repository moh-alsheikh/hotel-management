# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Booking Creation', type: :system do
  let(:hotel)        { create(:hotel) }
  let(:receptionist) { create(:user, :receptionist, hotel: hotel, password: 'Password123!') }
  let!(:room)        { create(:room, :double, hotel: hotel, number: '201') }
  let!(:guest)       { create(:guest, first_name: 'Jane', last_name: 'Smith') }

  def sign_in_as(user)
    visit new_user_session_path
    fill_in 'Email',    with: user.email
    fill_in 'Password', with: 'Password123!'
    click_button 'Log in'
  end

  before do
    sign_in_as receptionist
    visit new_booking_path
  end

  it 'creates a booking with valid data' do
    fill_in 'Check in',     with: (Date.today + 5).to_s
    fill_in 'Check out',    with: (Date.today + 8).to_s
    select 'Room 201',      from: 'Room'
    select 'Jane Smith',    from: 'Guest'
    fill_in 'Guests count', with: '2'
    click_button 'Create Booking'

    expect(page).to have_content('Booking created')
  end

  it 'keeps the form when invalid dates are submitted' do
    fill_in 'Check in',     with: (Date.today + 8).to_s
    fill_in 'Check out',    with: (Date.today + 5).to_s
    select 'Room 201',      from: 'Room'
    select 'Jane Smith',    from: 'Guest'
    fill_in 'Guests count', with: '1'
    click_button 'Create Booking'

    expect(page).to have_content('must be after check-in date')
  end
end

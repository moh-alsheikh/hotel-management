# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Booking Creation', type: :system do
  let(:hotel)        { create(:hotel) }
  let(:receptionist) { create(:user, :receptionist, hotel: hotel, password: 'Password123!') }
  let!(:room)        { create(:room, :double, hotel: hotel, number: '201') }
  let!(:guest)       { create(:guest, first_name: 'Jane', last_name: 'Smith') }

  before do
    login_as receptionist, scope: :user
    visit new_booking_path
  end

  it 'creates a booking with valid data' do
    fill_in 'Check-in Date',    with: (Date.today + 5).to_s
    fill_in 'Check-out Date',   with: (Date.today + 8).to_s
    select 'Room 201 (Double)',  from: 'Room'
    select 'Jane Smith',        from: 'Guest'
    fill_in 'Number of Guests', with: '2'
    click_button 'Create Booking'

    expect(page).to have_content('Booking created')
  end

  it 'keeps the form when invalid dates are submitted' do
    fill_in 'Check-in Date',    with: (Date.today + 8).to_s
    fill_in 'Check-out Date',   with: (Date.today + 5).to_s
    select 'Room 201 (Double)', from: 'Room'
    select 'Jane Smith',        from: 'Guest'
    fill_in 'Number of Guests', with: '1'
    click_button 'Create Booking'

    expect(page).to have_content('must be after check-in date')
  end
end

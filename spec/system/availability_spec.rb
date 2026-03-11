# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Availability Search', type: :system do
  let(:hotel)        { create(:hotel) }
  let(:receptionist) { create(:user, :receptionist, hotel: hotel, password: 'Password123!') }
  let!(:double_room) { create(:room, :double, hotel: hotel, number: '201') }
  let!(:suite_room)  { create(:room, :suite,  hotel: hotel, number: '301') }

  let(:check_in)  { Date.today + 5 }
  let(:check_out) { Date.today + 8 }

  before { login_as receptionist, scope: :user }

  # Chrome's native date inputs don't accept keyboard-typed "YYYY-MM-DD" reliably.
  # Setting via JavaScript directly is the only cross-platform approach.
  def fill_availability_dates(ci, co)
    page.execute_script("document.querySelector('input[name=check_in]').value = '#{ci}'")
    page.execute_script("document.querySelector('input[name=check_out]').value = '#{co}'")
  end

  describe 'searching for available rooms' do
    it 'shows available rooms after submitting the search form' do
      visit availability_path
      fill_availability_dates(check_in, check_out)
      click_button 'Search'

      expect(page).to have_content('Room 201')
      expect(page).to have_content('Room 301')
    end

    it 'shows the number of available rooms' do
      visit availability_path
      fill_availability_dates(check_in, check_out)
      click_button 'Search'

      expect(page).to have_content('2 rooms available')
    end

    it 'filters results by room type' do
      visit availability_path
      fill_availability_dates(check_in, check_out)
      select 'Suite', from: 'Room Type'
      click_button 'Search'

      expect(page).to have_content('Room 301')
      expect(page).not_to have_content('Room 201')
    end

    it 'shows an empty state when no rooms are available' do
      guest = create(:guest)
      create(:booking, hotel: hotel, room: double_room, guest: guest,
             status: :confirmed, check_in: check_in, check_out: check_out)
      create(:booking, hotel: hotel, room: suite_room, guest: guest,
             status: :confirmed, check_in: check_in, check_out: check_out)

      visit availability_path
      fill_availability_dates(check_in, check_out)
      click_button 'Search'

      expect(page).to have_content('No rooms available for the selected dates')
    end

    it 'shows "Book this room" links for each available room' do
      visit availability_path
      fill_availability_dates(check_in, check_out)
      click_button 'Search'

      expect(page).to have_link('Book this room', count: 2)
    end
  end

  describe 'navigating from availability to booking creation' do
    it 'navigates to the new booking form when "Book this room" is clicked' do
      visit availability_path
      fill_availability_dates(check_in, check_out)
      click_button 'Search'

      # Wait for Turbo Frame to finish updating before clicking
      expect(page).to have_content('rooms available')
      click_link 'Book this room', match: :first

      expect(page).to have_current_path(%r{/bookings/new}, url: false)
    end

    it 'pre-populates the room on the new booking form' do
      visit availability_path
      fill_availability_dates(check_in, check_out)
      click_button 'Search'

      within(find('h3', text: 'Room 201').ancestor('div.bg-white')) do
        click_link 'Book this room'
      end

      expect(page).to have_select('Room', selected: 'Room 201 (Double)')
    end
  end

  describe 'full booking creation flow from availability page' do
    let!(:guest) { create(:guest, first_name: 'Alice', last_name: 'Nguyen') }

    it 'creates a confirmed booking and shows the confirmation page' do
      visit availability_path
      fill_availability_dates(check_in, check_out)
      click_button 'Search'

      within(find('h3', text: 'Room 201').ancestor('div.bg-white')) do
        click_link 'Book this room'
      end

      select 'Alice Nguyen', from: 'Guest'
      fill_in 'Number of Guests', with: '2'
      click_button 'Create Booking'

      expect(page).to have_content('Booking created')
      expect(page).to have_content('Alice Nguyen')
      expect(page).to have_content('Confirmed')
    end
  end

  describe 'booking creation error paths' do
    let!(:guest) { create(:guest, first_name: 'Bob', last_name: 'Lee') }

    it 'shows validation error when guests_count exceeds room capacity' do
      visit new_booking_path(room_id: double_room.id, check_in: check_in, check_out: check_out)

      select 'Room 201 (Double)', from: 'Room'
      select 'Bob Lee',          from: 'Guest'
      fill_in 'Number of Guests', with: '10'
      click_button 'Create Booking'

      expect(page).to have_content('exceeds room capacity')
    end

    it 'shows validation error when dates violate min_stay_nights' do
      hotel.update!(min_stay_nights: 5)

      visit new_booking_path(room_id: double_room.id,
                              check_in:  check_in.to_s,
                              check_out: (check_in + 2).to_s)

      select 'Room 201 (Double)', from: 'Room'
      select 'Bob Lee',          from: 'Guest'
      fill_in 'Number of Guests', with: '1'
      click_button 'Create Booking'

      expect(page).to have_content('at least 5 night')
    end

    it 'shows error when the room is already booked for the period' do
      other_guest = create(:guest)
      create(:booking, hotel: hotel, room: double_room, guest: other_guest,
             status: :confirmed, check_in: check_in, check_out: check_out)

      visit new_booking_path(room_id: suite_room.id, check_in: check_in, check_out: check_out)

      select 'Room 301 (Suite)', from: 'Room'
      select 'Bob Lee',         from: 'Guest'
      fill_in 'Number of Guests', with: '1'

      # book the suite too to trigger unavailability
      create(:booking, hotel: hotel, room: suite_room, guest: other_guest,
             status: :confirmed, check_in: check_in, check_out: check_out)

      click_button 'Create Booking'

      expect(page).to have_content('not available for the selected dates')
    end
  end
end

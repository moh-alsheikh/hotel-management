# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Booking Management', type: :system do
  let(:hotel)        { create(:hotel) }
  let(:receptionist) { create(:user, :receptionist, hotel: hotel, password: 'Password123!') }
  let(:admin)        { create(:user, :admin, hotel: hotel, password: 'Password123!') }
  let(:room)         { create(:room, :double, hotel: hotel, number: '101') }
  let(:guest)        { create(:guest, first_name: 'John', last_name: 'Doe') }

  before { login_as receptionist, scope: :user }

  # ---------------------------------------------------------------------------
  # Check-in
  # ---------------------------------------------------------------------------
  describe 'checking in a guest' do
    let!(:booking) do
      create(:booking, hotel: hotel, room: room, guest: guest, status: :confirmed,
             check_in: Date.today, check_out: Date.today + 3)
    end

    it 'transitions booking to checked_in and shows the updated status badge' do
      visit booking_path(booking)

      click_button 'Check In'

      expect(page).to have_content('Checked in')
      expect(page).not_to have_button('Check In')
    end

    it 'shows the Check Out button after check-in' do
      visit booking_path(booking)

      click_button 'Check In'

      expect(page).to have_button('Check Out')
    end
  end

  # ---------------------------------------------------------------------------
  # Check-out
  # ---------------------------------------------------------------------------
  describe 'checking out a guest' do
    let!(:booking) do
      create(:booking, hotel: hotel, room: room, guest: guest, status: :checked_in,
             check_in: Date.today - 2, check_out: Date.today)
    end

    it 'transitions booking to checked_out and shows the updated status badge' do
      visit booking_path(booking)

      click_button 'Check Out'

      expect(page).to have_content('Checked out')
      expect(page).not_to have_button('Check Out')
    end
  end

  # ---------------------------------------------------------------------------
  # Cancel with reason
  # ---------------------------------------------------------------------------
  describe 'cancelling a booking' do
    let!(:booking) do
      create(:booking, hotel: hotel, room: room, guest: guest, status: :confirmed,
             check_in: Date.today + 5, check_out: Date.today + 8)
    end

    it 'cancels the booking and shows the updated status and reason' do
      visit booking_path(booking)

      find('summary', text: 'Cancel Booking').click
      fill_in 'Reason for cancellation', with: 'Guest requested cancellation'
      click_button 'Confirm Cancellation'

      expect(page).to have_content('Booking has been cancelled')
      expect(page).to have_content('Cancelled')
      expect(page).to have_content('Guest requested cancellation')
    end

    it 'does not cancel when no reason is provided' do
      visit booking_path(booking)

      find('summary', text: 'Cancel Booking').click
      click_button 'Confirm Cancellation'

      expect(page).to have_content('Confirmed')
    end
  end

  # ---------------------------------------------------------------------------
  # No-show
  # ---------------------------------------------------------------------------
  describe 'marking a booking as no-show' do
    let!(:booking) do
      create(:booking, hotel: hotel, room: room, guest: guest, status: :confirmed,
             check_in: Date.today, check_out: Date.today + 2)
    end

    it 'transitions the booking to no_show status' do
      visit booking_path(booking)

      accept_confirm { click_button 'Mark No-Show' }

      expect(page).to have_content('No show')
      expect(page).not_to have_button('Mark No-Show')
    end
  end

  # ---------------------------------------------------------------------------
  # Booking index filters
  # ---------------------------------------------------------------------------
  describe 'filtering bookings on the index page' do
    let(:room2) { create(:room, :suite, hotel: hotel, number: '201') }
    let(:guest2) { create(:guest, first_name: 'Jane', last_name: 'Smith') }

    let!(:confirmed_booking) do
      create(:booking, hotel: hotel, room: room, guest: guest, status: :confirmed,
             check_in: Date.today + 5, check_out: Date.today + 8)
    end
    let!(:cancelled_booking) do
      create(:booking, hotel: hotel, room: room2, guest: guest2, status: :cancelled,
             cancellation_reason: 'Changed plans',
             check_in: Date.today + 10, check_out: Date.today + 12)
    end

    it 'filters bookings by status' do
      visit bookings_path

      select 'Confirmed', from: 'Status'
      click_button 'Filter'

      expect(page).to have_content('John Doe')
      expect(page).not_to have_content('Jane Smith')
    end

    it 'shows all bookings when filter is cleared' do
      visit bookings_path(status: 'confirmed')

      click_link 'Clear'

      expect(page).to have_content('John Doe')
      expect(page).to have_content('Jane Smith')
    end

    it 'shows an empty state message when no bookings match the filter' do
      visit bookings_path

      select 'No show', from: 'Status'
      click_button 'Filter'

      expect(page).to have_content('No bookings found')
    end
  end

  # ---------------------------------------------------------------------------
  # Guest booking history
  # ---------------------------------------------------------------------------
  describe 'guest booking history on the guest show page' do
    let!(:booking1) do
      create(:booking, hotel: hotel, room: room, guest: guest, status: :confirmed,
             check_in: Date.today + 5, check_out: Date.today + 8)
    end

    it 'shows the booking history section on the guest page' do
      visit guest_path(guest)

      expect(page).to have_content('Booking History')
    end

    it 'lists the guest bookings in the history table' do
      visit guest_path(guest)

      expect(page).to have_content('Room 101')
      expect(page).to have_content('Confirmed')
    end

    it 'shows an empty state when the guest has no bookings' do
      new_guest = create(:guest, first_name: 'No', last_name: 'Bookings')

      visit guest_path(new_guest)

      expect(page).to have_content('No bookings found for this guest')
    end
  end
end

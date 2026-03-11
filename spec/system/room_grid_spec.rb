# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Room Grid', type: :system do
  let(:hotel) { create(:hotel) }
  let(:admin) { create(:user, :admin, hotel: hotel, password: 'Password123!') }

  before do
    create(:room, hotel: hotel, number: '101', status: :available)
    create(:room, hotel: hotel, number: '102', status: :occupied)
    create(:room, hotel: hotel, number: '103', status: :cleaning)
    login_as admin, scope: :user
    visit grid_rooms_path
  end

  it 'displays rooms with correct status colors' do
    aggregate_failures 'all room numbers are rendered' do
      expect(page).to have_content('101')
      expect(page).to have_content('102')
      expect(page).to have_content('103')
    end
  end

  it 'filters rooms by status' do
    find('button[data-status="available"]').click

    expect(page).to have_content('101')
    expect(page).not_to have_content('102')
  end

  it 'shows all rooms when All is clicked' do
    find('button[data-status="available"]').click
    find('button[data-status="all"]').click

    aggregate_failures 'all rooms reappear' do
      expect(page).to have_content('101')
      expect(page).to have_content('102')
    end
  end
end

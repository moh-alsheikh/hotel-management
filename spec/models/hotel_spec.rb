# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Hotel, type: :model do
  # ---------------------------------------------------------------------------
  # Factory sanity
  # ---------------------------------------------------------------------------
  describe 'factory' do
    it 'produces a valid hotel' do
      expect(build(:hotel)).to be_valid
    end
  end

  # ---------------------------------------------------------------------------
  # Associations
  # ---------------------------------------------------------------------------
  describe 'associations' do
    it { is_expected.to have_many(:rooms).dependent(:destroy) }
    it { is_expected.to have_many(:bookings).dependent(:destroy) }
    it { is_expected.to have_many(:users).dependent(:nullify) }
  end

  # ---------------------------------------------------------------------------
  # Presence validations
  # ---------------------------------------------------------------------------
  describe 'validations' do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:address) }
    it { is_expected.to validate_presence_of(:phone) }
    it { is_expected.to validate_presence_of(:email) }

    describe 'email uniqueness' do
      it 'is invalid when another hotel already uses the same email' do
        create(:hotel, email: 'shared@example.com')
        duplicate = build(:hotel, email: 'shared@example.com')

        expect(duplicate).not_to be_valid
        expect(duplicate.errors[:email]).to include('has already been taken')
      end

      it 'treats email uniqueness as case-insensitive' do
        create(:hotel, email: 'hotel@example.com')
        duplicate = build(:hotel, email: 'HOTEL@EXAMPLE.COM')

        expect(duplicate).not_to be_valid
      end
    end

    describe 'email format' do
      it 'rejects an address without an @ symbol' do
        hotel = build(:hotel, email: 'notanemail')
        expect(hotel).not_to be_valid
        expect(hotel.errors[:email]).to include('is not a valid email address')
      end

      it 'rejects an address missing the domain part' do
        hotel = build(:hotel, email: 'missing@')
        expect(hotel).not_to be_valid
      end

      it 'rejects an address missing the local part' do
        hotel = build(:hotel, email: '@nodomain.com')
        expect(hotel).not_to be_valid
      end

      it 'accepts a well-formed email address' do
        hotel = build(:hotel, email: 'valid@domain.com')
        expect(hotel).to be_valid
      end
    end
  end

  # ---------------------------------------------------------------------------
  # Instance methods
  # ---------------------------------------------------------------------------
  describe '#current_occupancy_rate' do
    let(:hotel) { create(:hotel) }

    context 'when the hotel has no rooms' do
      it 'returns 0.0' do
        expect(hotel.current_occupancy_rate).to eq(0.0)
      end
    end

    context 'when the hotel has a mix of room statuses' do
      before do
        create(:room, hotel: hotel, status: :occupied)
        create(:room, hotel: hotel, status: :occupied)
        create(:room, hotel: hotel, status: :available)
        create(:room, hotel: hotel, status: :cleaning)
      end

      it 'returns the percentage of occupied rooms rounded to 2 decimal places' do
        # 2 occupied out of 4 total = 50.0%
        expect(hotel.current_occupancy_rate).to eq(50.0)
      end
    end

    context 'when all rooms are occupied' do
      before { create_list(:room, 3, hotel: hotel, status: :occupied) }

      it 'returns 100.0' do
        expect(hotel.current_occupancy_rate).to eq(100.0)
      end
    end

    context 'when no rooms are occupied' do
      before { create_list(:room, 2, hotel: hotel, status: :available) }

      it 'returns 0.0' do
        expect(hotel.current_occupancy_rate).to eq(0.0)
      end
    end
  end
end

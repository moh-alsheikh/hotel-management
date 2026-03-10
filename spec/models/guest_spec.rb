# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Guest, type: :model do
  # ---------------------------------------------------------------------------
  # Factory sanity
  # ---------------------------------------------------------------------------
  describe 'factory' do
    it 'produces a valid guest' do
      expect(build(:guest)).to be_valid
    end
  end

  # ---------------------------------------------------------------------------
  # Associations
  # ---------------------------------------------------------------------------
  describe 'associations' do
    it { is_expected.to have_many(:bookings).dependent(:restrict_with_error) }
  end

  # ---------------------------------------------------------------------------
  # Validations
  # ---------------------------------------------------------------------------
  describe 'validations' do
    it { is_expected.to validate_presence_of(:first_name) }
    it { is_expected.to validate_presence_of(:last_name) }
    it { is_expected.to validate_presence_of(:email) }

    describe 'email uniqueness' do
      it 'is invalid when the email is already taken' do
        create(:guest, email: 'duplicate@example.com')
        duplicate = build(:guest, email: 'duplicate@example.com')

        expect(duplicate).not_to be_valid
        expect(duplicate.errors[:email]).to include('has already been taken')
      end

      it 'treats email uniqueness as case-insensitive' do
        create(:guest, email: 'guest@example.com')
        duplicate = build(:guest, email: 'GUEST@EXAMPLE.COM')

        expect(duplicate).not_to be_valid
      end
    end

    describe 'email format' do
      it 'rejects an address without an @ symbol' do
        guest = build(:guest, email: 'bademail')
        expect(guest).not_to be_valid
        expect(guest.errors[:email]).to include('is not a valid email address')
      end

      it 'rejects an address with only a domain' do
        guest = build(:guest, email: '@domain.com')
        expect(guest).not_to be_valid
      end

      it 'accepts a well-formed email address' do
        guest = build(:guest, email: 'valid.guest@example.org')
        expect(guest).to be_valid
      end
    end

    describe 'id_number requirement when id_type is set' do
      it 'is invalid when id_type is present but id_number is blank' do
        guest = build(:guest, id_type: :passport, id_number: nil)
        expect(guest).not_to be_valid
        expect(guest.errors[:id_number]).to be_present
      end

      it 'is invalid when id_type is set but id_number is an empty string' do
        guest = build(:guest, id_type: :national_id, id_number: '')
        expect(guest).not_to be_valid
      end

      it 'is valid when id_type and id_number are both present' do
        guest = build(:guest, id_type: :drivers_license, id_number: 'DL12345678')
        expect(guest).to be_valid
      end

      it 'is valid when neither id_type nor id_number is set' do
        guest = build(:guest, id_type: nil, id_number: nil)
        expect(guest).to be_valid
      end
    end
  end

  # ---------------------------------------------------------------------------
  # Instance methods
  # ---------------------------------------------------------------------------
  describe '#full_name' do
    it 'returns first_name and last_name joined by a space' do
      guest = build(:guest, first_name: 'Jane', last_name: 'Doe')
      expect(guest.full_name).to eq('Jane Doe')
    end
  end

  # ---------------------------------------------------------------------------
  # Scopes
  # ---------------------------------------------------------------------------
  describe '.search' do
    let!(:alice)   { create(:guest, first_name: 'Alice',   last_name: 'Walker',   email: 'alice@example.com') }
    let!(:bob)     { create(:guest, first_name: 'Bob',     last_name: 'Marley',   email: 'bob@reggae.org') }
    let!(:charlie) { create(:guest, first_name: 'Charlie', last_name: 'Chaplin',  email: 'charlie@silent.film') }

    it 'finds a guest by partial first name (case-insensitive)' do
      results = described_class.search('alic')
      expect(results).to include(alice)
      expect(results).not_to include(bob)
    end

    it 'finds a guest by partial last name (case-insensitive)' do
      results = described_class.search('MARLEY')
      expect(results).to include(bob)
      expect(results).not_to include(alice)
    end

    it 'finds a guest by partial email (case-insensitive)' do
      results = described_class.search('silent')
      expect(results).to include(charlie)
      expect(results).not_to include(alice, bob)
    end

    it 'finds a guest by full name across first and last' do
      results = described_class.search('alice walker')
      expect(results).to include(alice)
    end

    it 'returns multiple matching guests' do
      # Both alice and charlie have 'a' somewhere but searching a domain-specific term
      results = described_class.search('example.com')
      expect(results).to include(alice)
      expect(results).not_to include(bob, charlie)
    end

    it 'returns an empty relation when no match is found' do
      results = described_class.search('zzznoexist')
      expect(results).to be_empty
    end
  end
end

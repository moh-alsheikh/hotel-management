# frozen_string_literal: true

require 'rails_helper'

RSpec.describe AvailabilityPolicy, type: :policy do
  let(:hotel) { create(:hotel) }

  subject(:policy) { described_class.new(user, :availability) }

  context 'when the user is an admin' do
    let(:user) { create(:user, :admin, hotel: hotel) }

    it { is_expected.to permit_action(:index) }
  end

  context 'when the user is a receptionist' do
    let(:user) { create(:user, :receptionist, hotel: hotel) }

    it { is_expected.to permit_action(:index) }
  end

  context 'when the user is housekeeping' do
    let(:user) { create(:user, :housekeeping, hotel: hotel) }

    it { is_expected.to permit_action(:index) }
  end

  # Guests can browse availability (read-only, hotel-scoped, available rooms
  # only). See AvailabilityPolicy for the full security rationale.
  context 'when the user has a guest role' do
    let(:user) { create(:user, :guest_role, hotel: hotel) }

    it { is_expected.to permit_action(:index) }
  end
end

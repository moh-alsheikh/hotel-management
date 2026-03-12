# frozen_string_literal: true

require 'rails_helper'

RSpec.describe GuestPolicy, type: :policy do
  subject(:policy) { described_class.new(user, guest) }

  let(:hotel) { create(:hotel) }
  let(:guest) { create(:guest) }

  # ---------------------------------------------------------------------------
  # Admin
  # ---------------------------------------------------------------------------
  context 'when the user is an admin' do
    let(:user) { create(:user, :admin, hotel: hotel) }

    it { is_expected.to permit_action(:index) }
    it { is_expected.to permit_action(:show) }
    it { is_expected.to permit_action(:create) }
    it { is_expected.to permit_action(:update) }
    it { is_expected.to permit_action(:destroy) }
  end

  # ---------------------------------------------------------------------------
  # Manager — full access except destroy
  # ---------------------------------------------------------------------------
  context 'when the user is a manager' do
    let(:user) { create(:user, :manager, hotel: hotel) }

    it { is_expected.to permit_action(:index) }
    it { is_expected.to permit_action(:show) }
    it { is_expected.to permit_action(:create) }
    it { is_expected.to permit_action(:update) }

    it { is_expected.to forbid_action(:destroy) }
  end

  # ---------------------------------------------------------------------------
  # Receptionist
  # ---------------------------------------------------------------------------
  context 'when the user is a receptionist' do
    let(:user) { create(:user, :receptionist, hotel: hotel) }

    it { is_expected.to permit_action(:index) }
    it { is_expected.to permit_action(:show) }
    it { is_expected.to permit_action(:create) }
    it { is_expected.to permit_action(:update) }

    it { is_expected.to forbid_action(:destroy) }
  end

  # ---------------------------------------------------------------------------
  # Housekeeping — denied entirely
  # ---------------------------------------------------------------------------
  context 'when the user is housekeeping staff' do
    let(:user) { create(:user, :housekeeping, hotel: hotel) }

    it { is_expected.to forbid_action(:index) }
    it { is_expected.to forbid_action(:show) }
    it { is_expected.to forbid_action(:create) }
    it { is_expected.to forbid_action(:update) }
    it { is_expected.to forbid_action(:destroy) }
  end

  # ---------------------------------------------------------------------------
  # Guest role — denied entirely
  # ---------------------------------------------------------------------------
  context 'when the user has the guest role' do
    let(:user) { create(:user, :guest_role, hotel: hotel) }

    it { is_expected.to forbid_action(:index) }
    it { is_expected.to forbid_action(:show) }
    it { is_expected.to forbid_action(:create) }
    it { is_expected.to forbid_action(:update) }
    it { is_expected.to forbid_action(:destroy) }
  end
end

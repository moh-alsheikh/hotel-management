# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DashboardPolicy, type: :policy do
  let(:hotel) { create(:hotel) }

  subject(:policy) { described_class.new(user, :dashboard) }

  # ---------------------------------------------------------------------------
  # Admin — full access (managing_staff? includes admin)
  # ---------------------------------------------------------------------------
  context 'when the user is an admin' do
    let(:user) { create(:user, :admin, hotel: hotel) }

    it { is_expected.to permit_action(:show) }
  end

  # ---------------------------------------------------------------------------
  # Manager — full access via managing_staff?
  # ---------------------------------------------------------------------------
  context 'when the user is a manager' do
    let(:user) { create(:user, :manager, hotel: hotel) }

    it { is_expected.to permit_action(:show) }
  end

  # ---------------------------------------------------------------------------
  # Receptionist — full access via managing_staff?
  # ---------------------------------------------------------------------------
  context 'when the user is a receptionist' do
    let(:user) { create(:user, :receptionist, hotel: hotel) }

    it { is_expected.to permit_action(:show) }
  end

  # ---------------------------------------------------------------------------
  # Housekeeping — now explicitly granted access (added in staff-management)
  # ---------------------------------------------------------------------------
  context 'when the user is housekeeping staff' do
    let(:user) { create(:user, :housekeeping, hotel: hotel) }

    it { is_expected.to permit_action(:show) }
  end

  # ---------------------------------------------------------------------------
  # Guest role — denied dashboard access
  # ---------------------------------------------------------------------------
  context 'when the user has the guest role' do
    let(:user) { create(:user, :guest_role, hotel: hotel) }

    it { is_expected.to forbid_action(:show) }
  end
end

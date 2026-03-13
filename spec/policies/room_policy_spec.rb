# frozen_string_literal: true

require 'rails_helper'

RSpec.describe RoomPolicy, type: :policy do
  subject(:policy) { described_class.new(user, room) }

  let(:hotel) { create(:hotel) }
  let(:room)  { create(:room, hotel: hotel) }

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
    it { is_expected.to permit_action(:update_status) }
  end

  # ---------------------------------------------------------------------------
  # Manager — can create/update rooms, cannot destroy, can update_status
  # ---------------------------------------------------------------------------
  context 'when the user is a manager' do
    let(:user) { create(:user, :manager, hotel: hotel) }

    it { is_expected.to permit_action(:index) }
    it { is_expected.to permit_action(:show) }
    it { is_expected.to permit_action(:create) }
    it { is_expected.to permit_action(:update) }
    it { is_expected.to permit_action(:update_status) }

    it { is_expected.to forbid_action(:destroy) }
  end

  # ---------------------------------------------------------------------------
  # Receptionist — read + update_status only, no create/update/destroy
  # ---------------------------------------------------------------------------
  context 'when the user is a receptionist' do
    let(:user) { create(:user, :receptionist, hotel: hotel) }

    it { is_expected.to permit_action(:index) }
    it { is_expected.to permit_action(:show) }
    it { is_expected.to permit_action(:update_status) }

    it { is_expected.to forbid_action(:create) }
    it { is_expected.to forbid_action(:update) }
    it { is_expected.to forbid_action(:destroy) }
  end

  # ---------------------------------------------------------------------------
  # Housekeeping — read + update_status only, no create/update/destroy
  # ---------------------------------------------------------------------------
  context 'when the user is housekeeping staff' do
    let(:user) { create(:user, :housekeeping, hotel: hotel) }

    it { is_expected.to permit_action(:index) }
    it { is_expected.to permit_action(:show) }
    it { is_expected.to permit_action(:update_status) }

    it { is_expected.to forbid_action(:create) }
    it { is_expected.to forbid_action(:update) }
    it { is_expected.to forbid_action(:destroy) }
  end

  # ---------------------------------------------------------------------------
  # Guest role — denied all room actions
  # ---------------------------------------------------------------------------
  context 'when the user has the guest role' do
    let(:user) { create(:user, :guest_role, hotel: hotel) }

    it { is_expected.to forbid_action(:index) }
    it { is_expected.to forbid_action(:show) }
    it { is_expected.to forbid_action(:create) }
    it { is_expected.to forbid_action(:update) }
    it { is_expected.to forbid_action(:destroy) }
    it { is_expected.to forbid_action(:update_status) }
  end
end

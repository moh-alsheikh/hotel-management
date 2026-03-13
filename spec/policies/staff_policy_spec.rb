# frozen_string_literal: true

require 'rails_helper'

RSpec.describe StaffPolicy, type: :policy do
  let(:hotel)       { create(:hotel) }
  let(:staff_member) { create(:user, :receptionist, hotel: hotel) }

  subject(:policy) { described_class.new(user, staff_member) }

  # ---------------------------------------------------------------------------
  # Admin — full access
  # ---------------------------------------------------------------------------
  context 'when the user is an admin' do
    let(:user) { create(:user, :admin, hotel: hotel) }

    it { is_expected.to permit_action(:index) }
    it { is_expected.to permit_action(:new) }
    it { is_expected.to permit_action(:create) }
    it { is_expected.to permit_action(:edit) }
    it { is_expected.to permit_action(:update) }
  end

  # ---------------------------------------------------------------------------
  # Manager — no access to staff management
  # ---------------------------------------------------------------------------
  context 'when the user is a manager' do
    let(:user) { create(:user, :manager, hotel: hotel) }

    it { is_expected.to forbid_action(:index) }
    it { is_expected.to forbid_action(:new) }
    it { is_expected.to forbid_action(:create) }
    it { is_expected.to forbid_action(:edit) }
    it { is_expected.to forbid_action(:update) }
  end

  # ---------------------------------------------------------------------------
  # Receptionist — no access to staff management
  # ---------------------------------------------------------------------------
  context 'when the user is a receptionist' do
    let(:user) { create(:user, :receptionist, hotel: hotel) }

    it { is_expected.to forbid_action(:index) }
    it { is_expected.to forbid_action(:new) }
    it { is_expected.to forbid_action(:create) }
    it { is_expected.to forbid_action(:edit) }
    it { is_expected.to forbid_action(:update) }
  end

  # ---------------------------------------------------------------------------
  # Housekeeping — no access to staff management
  # ---------------------------------------------------------------------------
  context 'when the user is housekeeping staff' do
    let(:user) { create(:user, :housekeeping, hotel: hotel) }

    it { is_expected.to forbid_action(:index) }
    it { is_expected.to forbid_action(:new) }
    it { is_expected.to forbid_action(:create) }
    it { is_expected.to forbid_action(:edit) }
    it { is_expected.to forbid_action(:update) }
  end

  # ---------------------------------------------------------------------------
  # Guest role — no access to staff management
  # ---------------------------------------------------------------------------
  context 'when the user has the guest role' do
    let(:user) { create(:user, :guest_role, hotel: hotel) }

    it { is_expected.to forbid_action(:index) }
    it { is_expected.to forbid_action(:new) }
    it { is_expected.to forbid_action(:create) }
    it { is_expected.to forbid_action(:edit) }
    it { is_expected.to forbid_action(:update) }
  end

  # ---------------------------------------------------------------------------
  # StaffPolicy::Scope
  # ---------------------------------------------------------------------------
  describe 'Scope' do
    let!(:receptionist) { create(:user, :receptionist, hotel: hotel) }
    let!(:manager_user) { create(:user, :manager,      hotel: hotel) }
    let!(:housekeeper)  { create(:user, :housekeeping, hotel: hotel) }
    let!(:guest_user)   { create(:user, :guest_role,   hotel: hotel) }

    subject(:scope) { described_class::Scope.new(user, User).resolve }

    context 'when the user is an admin' do
      let(:user) { create(:user, :admin, hotel: hotel) }

      it 'returns all non-guest users' do
        expect(scope).to include(receptionist, manager_user, housekeeper, user)
      end

      it 'excludes guest-role users' do
        expect(scope).not_to include(guest_user)
      end
    end

    context 'when the user is a manager' do
      let(:user) { create(:user, :manager, hotel: hotel) }

      it 'returns an empty result set' do
        expect(scope).to be_empty
      end
    end

    context 'when the user is a receptionist' do
      let(:user) { create(:user, :receptionist, hotel: hotel) }

      it 'returns an empty result set' do
        expect(scope).to be_empty
      end
    end

    context 'when the user is housekeeping staff' do
      let(:user) { create(:user, :housekeeping, hotel: hotel) }

      it 'returns an empty result set' do
        expect(scope).to be_empty
      end
    end

    context 'when the user has the guest role' do
      let(:user) { create(:user, :guest_role, hotel: hotel) }

      it 'returns an empty result set' do
        expect(scope).to be_empty
      end
    end
  end
end

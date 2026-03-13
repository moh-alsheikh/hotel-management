# frozen_string_literal: true

require 'rails_helper'

RSpec.describe BookingPolicy, type: :policy do
  let(:hotel)   { create(:hotel) }
  let(:room)    { create(:room, hotel: hotel) }
  let(:guest)   { create(:guest) }
  let(:booking) { create(:booking, hotel: hotel, room: room, guest: guest) }

  subject(:policy) { described_class.new(user, booking) }

  # ---------------------------------------------------------------------------
  # Admin
  # ---------------------------------------------------------------------------
  context 'when the user is an admin' do
    let(:user) { create(:user, :admin, hotel: hotel) }

    it { is_expected.to permit_action(:index) }
    it { is_expected.to permit_action(:show) }
    it { is_expected.to permit_action(:create) }
    it { is_expected.to permit_action(:update) }
    it { is_expected.to permit_action(:check_in) }
    it { is_expected.to permit_action(:check_out) }
    it { is_expected.to permit_action(:cancel) }
    it { is_expected.to permit_action(:no_show) }
    it { is_expected.to permit_action(:destroy) }
  end

  # ---------------------------------------------------------------------------
  # Manager — same CRUD access as receptionist, cannot destroy
  # ---------------------------------------------------------------------------
  context 'when the user is a manager' do
    let(:user) { create(:user, :manager, hotel: hotel) }

    it { is_expected.to permit_action(:index) }
    it { is_expected.to permit_action(:show) }
    it { is_expected.to permit_action(:create) }
    it { is_expected.to permit_action(:update) }
    it { is_expected.to permit_action(:check_in) }
    it { is_expected.to permit_action(:check_out) }
    it { is_expected.to permit_action(:cancel) }
    it { is_expected.to permit_action(:no_show) }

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
    it { is_expected.to permit_action(:check_in) }
    it { is_expected.to permit_action(:check_out) }
    it { is_expected.to permit_action(:cancel) }
    it { is_expected.to permit_action(:no_show) }

    it { is_expected.to forbid_action(:destroy) }
  end

  # ---------------------------------------------------------------------------
  # Housekeeping — denied all booking actions
  # ---------------------------------------------------------------------------
  context 'when the user is housekeeping staff' do
    let(:user) { create(:user, :housekeeping, hotel: hotel) }

    it { is_expected.to forbid_action(:index) }
    it { is_expected.to forbid_action(:show) }
    it { is_expected.to forbid_action(:create) }
    it { is_expected.to forbid_action(:update) }
    it { is_expected.to forbid_action(:check_in) }
    it { is_expected.to forbid_action(:check_out) }
    it { is_expected.to forbid_action(:cancel) }
    it { is_expected.to forbid_action(:no_show) }
    it { is_expected.to forbid_action(:destroy) }
  end

  # ---------------------------------------------------------------------------
  # Guest role user — own booking
  # Ownership is established by matching user.email with booking.guest.email
  # ---------------------------------------------------------------------------
  context 'when the user has the guest role and owns the booking' do
    let(:user)    { create(:user, :guest_role, hotel: hotel) }
    let(:guest)   { create(:guest, email: user.email) }
    let(:booking) { create(:booking, hotel: hotel, room: room, guest: guest) }

    it 'permits show for their own booking' do
      expect(policy).to permit_action(:show)
    end

    it { is_expected.to forbid_action(:index) }
    it { is_expected.to forbid_action(:create) }
    it { is_expected.to forbid_action(:update) }
    it { is_expected.to forbid_action(:check_in) }
    it { is_expected.to forbid_action(:check_out) }
    it { is_expected.to forbid_action(:cancel) }
    it { is_expected.to forbid_action(:destroy) }
  end

  # ---------------------------------------------------------------------------
  # Guest role user — someone else's booking
  # ---------------------------------------------------------------------------
  context "when the user has the guest role and does not own the booking" do
    let(:user) { create(:user, :guest_role, hotel: hotel) }
    # booking uses the top-level :guest whose email differs from user.email

    it { is_expected.to forbid_action(:show) }
    it { is_expected.to forbid_action(:index) }
    it { is_expected.to forbid_action(:create) }
    it { is_expected.to forbid_action(:destroy) }
  end

  # ---------------------------------------------------------------------------
  # BookingPolicy::Scope — no_show visibility
  # ---------------------------------------------------------------------------
  describe 'Scope' do
    let(:guest_record) { create(:guest) }
    let(:room2)        { create(:room, hotel: hotel) }

    let!(:confirmed_booking) do
      create(:booking, hotel: hotel, room: room, guest: guest_record, status: :confirmed)
    end
    let!(:no_show_booking) do
      create(:booking, hotel: hotel, room: room2, guest: guest_record, status: :no_show)
    end

    subject(:scope) { described_class::Scope.new(user, Booking).resolve }

    context 'when the user is an admin' do
      let(:user) { create(:user, :admin, hotel: hotel) }

      it 'includes no_show bookings' do
        expect(scope).to include(no_show_booking)
      end
    end

    context 'when the user is a manager' do
      let(:user) { create(:user, :manager, hotel: hotel) }

      it 'includes all bookings (global scope like admin)' do
        expect(scope).to include(confirmed_booking, no_show_booking)
      end
    end

    context 'when the user is a receptionist' do
      let(:user) { create(:user, :receptionist, hotel: hotel) }

      it 'includes no_show bookings scoped to the hotel' do
        expect(scope).to include(no_show_booking)
      end
    end

    context 'when the user has the guest role' do
      let(:other_guest)   { create(:guest) }
      let(:other_room)    { create(:room, hotel: hotel) }
      let(:other_booking) { create(:booking, hotel: hotel, room: other_room, guest: other_guest, status: :confirmed) }
      let(:user)          { create(:user, :guest_role, hotel: hotel) }

      it 'does not expose bookings from other guests' do
        other_booking
        expect(scope).not_to include(other_booking)
      end
    end
  end
end

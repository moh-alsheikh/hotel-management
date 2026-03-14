# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Payment, type: :model do
  # ---------------------------------------------------------------------------
  # Shared helpers
  # ---------------------------------------------------------------------------
  let(:hotel)   { create(:hotel) }
  let(:room)    { create(:room, hotel: hotel, price_per_night: 200.00) }
  let(:guest)   { create(:guest) }
  let(:user)    { create(:user, :receptionist, hotel: hotel) }
  let(:booking) do
    create(:booking,
           hotel:      hotel,
           room:       room,
           guest:      guest,
           check_in:   Date.today + 1,
           check_out:  Date.today + 4)
  end

  # ---------------------------------------------------------------------------
  # Factory sanity
  # ---------------------------------------------------------------------------
  describe 'factory' do
    it 'produces a valid payment' do
      payment = build(:payment, booking: booking, received_by: user)
      expect(payment).to be_valid
    end
  end

  # ---------------------------------------------------------------------------
  # Associations
  # ---------------------------------------------------------------------------
  describe 'associations' do
    it { is_expected.to belong_to(:booking) }
    it { is_expected.to belong_to(:received_by).class_name('User') }
  end

  # ---------------------------------------------------------------------------
  # Validations — presence
  # ---------------------------------------------------------------------------
  describe 'validations' do
    subject { build(:payment, booking: booking, received_by: user) }

    it { is_expected.to validate_presence_of(:amount) }
    it { is_expected.to validate_presence_of(:payment_method) }
    it { is_expected.to validate_presence_of(:status) }

    # payment_date has a before_validation callback that always sets it,
    # so the presence validator is tested via explicit nil + callback bypass.
    it 'is invalid when payment_date is explicitly nil and callback is bypassed' do
      payment = build(:payment, booking: booking, received_by: user)
      payment.payment_date = nil
      # Skip callback to test the validator directly
      allow(payment).to receive(:set_default_payment_date)
      expect(payment).not_to be_valid
      expect(payment.errors[:payment_date]).to be_present
    end

    describe 'amount' do
      it 'is invalid when amount is 0' do
        payment = build(:payment, booking: booking, received_by: user, amount: 0)
        expect(payment).not_to be_valid
        expect(payment.errors[:amount]).to be_present
      end

      it 'is invalid when amount is negative' do
        payment = build(:payment, booking: booking, received_by: user, amount: -10)
        expect(payment).not_to be_valid
        expect(payment.errors[:amount]).to be_present
      end

      it 'is valid when amount is positive' do
        payment = build(:payment, booking: booking, received_by: user, amount: 50.00)
        expect(payment).to be_valid
      end
    end
  end

  # ---------------------------------------------------------------------------
  # Enums
  # ---------------------------------------------------------------------------
  describe 'enums' do
    it 'defines payment_method values: cash, credit_card, check, bank_transfer, deposit' do
      expect(Payment.payment_methods.keys).to match_array(%w[cash credit_card check bank_transfer deposit])
    end

    it 'defines status values: completed, refunded' do
      expect(Payment.statuses.keys).to match_array(%w[completed refunded])
    end
  end

  # ---------------------------------------------------------------------------
  # Callbacks
  # ---------------------------------------------------------------------------
  describe 'before_validation :set_default_payment_date' do
    it 'sets payment_date to current time when not provided' do
      payment = build(:payment, booking: booking, received_by: user, payment_date: nil)
      payment.valid?
      expect(payment.payment_date).to be_present
      expect(payment.payment_date).to be_within(5.seconds).of(Time.current)
    end

    it 'does not overwrite an explicitly provided payment_date' do
      explicit_date = 2.days.ago
      payment = build(:payment, booking: booking, received_by: user, payment_date: explicit_date)
      payment.valid?
      expect(payment.payment_date).to be_within(1.second).of(explicit_date)
    end
  end

  # ---------------------------------------------------------------------------
  # Scopes
  # ---------------------------------------------------------------------------
  describe '.completed' do
    let!(:completed_payment) { create(:payment, :completed, booking: booking, received_by: user) }
    let!(:refunded_payment)  { create(:payment, :refunded,  booking: booking, received_by: user) }

    it 'includes completed payments' do
      expect(described_class.completed).to include(completed_payment)
    end

    it 'excludes refunded payments' do
      expect(described_class.completed).not_to include(refunded_payment)
    end
  end

  describe '.for_date' do
    # Use Time.zone.today so the scope's timezone-aware calculation matches.
    let(:today)     { Time.zone.today }
    let(:yesterday) { today - 1 }

    let!(:todays_payment) do
      create(:payment,
             booking:      booking,
             received_by:  user,
             payment_date: Time.zone.local(today.year, today.month, today.day, 12, 0, 0))
    end

    let!(:yesterdays_payment) do
      create(:payment,
             booking:      booking,
             received_by:  user,
             payment_date: Time.zone.local(yesterday.year, yesterday.month, yesterday.day, 12, 0, 0))
    end

    it 'includes payments on the given date' do
      expect(described_class.for_date(today)).to include(todays_payment)
    end

    it 'excludes payments on other dates' do
      expect(described_class.for_date(today)).not_to include(yesterdays_payment)
    end

    it 'returns payments for yesterday when queried by yesterday' do
      expect(described_class.for_date(yesterday)).to include(yesterdays_payment)
    end
  end

  # ---------------------------------------------------------------------------
  # Booking#amount_paid
  # ---------------------------------------------------------------------------
  describe 'Booking#amount_paid' do
    it 'sums all completed payments for the booking' do
      create(:payment, :completed, booking: booking, received_by: user, amount: 100.00)
      create(:payment, :completed, booking: booking, received_by: user, amount: 50.00)
      expect(booking.amount_paid).to eq(150.00)
    end

    it 'excludes refunded payments from the sum' do
      create(:payment, :completed, booking: booking, received_by: user, amount: 200.00)
      create(:payment, :refunded,  booking: booking, received_by: user, amount: 50.00)
      expect(booking.amount_paid).to eq(200.00)
    end

    it 'returns 0 when no payments exist' do
      expect(booking.amount_paid).to eq(0)
    end
  end

  # ---------------------------------------------------------------------------
  # Booking#outstanding_balance
  # ---------------------------------------------------------------------------
  describe 'Booking#outstanding_balance' do
    context 'when total_amount is set' do
      before { booking.update_column(:total_amount, 600.00) }

      it 'returns total_amount minus completed payments' do
        create(:payment, :completed, booking: booking, received_by: user, amount: 200.00)
        expect(booking.outstanding_balance).to eq(400.00)
      end

      it 'returns 0 when fully paid' do
        create(:payment, :completed, booking: booking, received_by: user, amount: 600.00)
        expect(booking.outstanding_balance).to eq(0)
      end

      it 'returns 0 (not negative) when overpaid' do
        create(:payment, :completed, booking: booking, received_by: user, amount: 700.00)
        expect(booking.outstanding_balance).to eq(0)
      end

      it 'returns the full total_amount when no payments exist' do
        expect(booking.outstanding_balance).to eq(600.00)
      end
    end

    context 'when total_amount is nil' do
      before { booking.update_column(:total_amount, nil) }

      it 'returns 0' do
        expect(booking.outstanding_balance).to eq(0)
      end
    end
  end
end

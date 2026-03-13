# frozen_string_literal: true

require 'rails_helper'

RSpec.describe BookingMailer, type: :mailer do
  let(:hotel)   { create(:hotel, name: 'Grand Hotel') }
  let(:room)    { create(:room, :suite, hotel: hotel, number: '301') }
  let(:guest)   { create(:guest, email: 'guest@example.com') }
  let(:booking) do
    create(:booking,
           hotel:     hotel,
           room:      room,
           guest:     guest,
           status:    :confirmed,
           check_in:  Date.parse('2026-04-01'),
           check_out: Date.parse('2026-04-05'))
  end

  describe '#confirmation' do
    subject(:mail) { described_class.confirmation(booking) }

    it 'sends to the guest email' do
      expect(mail.to).to include(guest.email)
    end

    it 'has a subject containing "Booking Confirmed"' do
      expect(mail.subject).to include('Booking Confirmed')
    end

    it 'includes the room number in the subject' do
      expect(mail.subject).to include(room.number)
    end

    it 'includes the check-in date in the HTML body' do
      expect(mail.html_part.body.decoded).to include('April 01')
    end

    it 'includes the check-out date in the HTML body' do
      expect(mail.html_part.body.decoded).to include('April 05')
    end

    it 'includes the hotel name in the HTML body' do
      expect(mail.html_part.body.decoded).to include(hotel.name)
    end

    it 'includes the room number in the HTML body' do
      expect(mail.html_part.body.decoded).to include(room.number)
    end

    it 'includes the formatted total price in the HTML body' do
      expect(mail.html_part.body.decoded).to include('1,600')
    end

    it 'includes the check-in date in the text body' do
      expect(mail.text_part.body.decoded).to include('April 01')
    end

    context 'when deposit is required' do
      before do
        booking.update_columns(deposit_required: true, deposit_amount: 400.00)
      end

      it 'includes deposit information in the HTML body' do
        expect(mail.html_part.body.decoded).to include('400')
      end
    end
  end

  describe '#cancellation' do
    let(:booking) do
      create(:booking,
             hotel:               hotel,
             room:                room,
             guest:               guest,
             status:              :cancelled,
             check_in:            Date.parse('2026-04-01'),
             check_out:           Date.parse('2026-04-05'),
             cancellation_reason: 'Guest changed plans')
    end

    subject(:mail) { described_class.cancellation(booking) }

    it 'sends to the guest email' do
      expect(mail.to).to include(guest.email)
    end

    it 'has a subject containing "Cancelled"' do
      expect(mail.subject).to match(/cancelled/i)
    end

    it 'includes the hotel name in the HTML body' do
      expect(mail.html_part.body.decoded).to include(hotel.name)
    end

    it 'includes the original check-in date in the HTML body' do
      expect(mail.html_part.body.decoded).to include('01 April 2026')
    end

    it 'includes the original check-out date in the HTML body' do
      expect(mail.html_part.body.decoded).to include('05 April 2026')
    end

    it 'includes the cancellation reason in the HTML body' do
      expect(mail.html_part.body.decoded).to include('Guest changed plans')
    end

    context 'when no cancellation reason is given' do
      before { booking.update_column(:cancellation_reason, nil) }

      it 'still renders without error' do
        expect { mail.html_part.body.decoded }.not_to raise_error
      end
    end
  end

  describe '#checkout_confirmation' do
    let(:checkout_booking) do
      create(:booking,
             hotel:     hotel,
             room:      room,
             guest:     guest,
             status:    :checked_out,
             check_in:  Date.parse('2026-04-01'),
             check_out: Date.parse('2026-04-05'))
    end

    subject(:mail) { described_class.checkout_confirmation(checkout_booking) }

    it 'sends to the correct guest email' do
      expect(mail.to).to include(guest.email)
    end

    it 'has a subject containing the hotel name' do
      expect(mail.subject).to include(hotel.name)
    end

    it 'has a subject indicating checkout confirmation' do
      expect(mail.subject).to match(/checkout confirmation/i)
    end

    it 'includes the hotel name in the HTML body' do
      expect(mail.html_part.body.decoded).to include(hotel.name)
    end

    it 'includes the guest full name in the HTML body' do
      expect(mail.html_part.body.decoded).to include(guest.full_name)
    end

    it 'includes the room number in the HTML body' do
      expect(mail.html_part.body.decoded).to include(room.number)
    end

    it 'includes the check-in date in the HTML body' do
      expect(mail.html_part.body.decoded).to include('April 01, 2026')
    end

    it 'includes the check-out date in the HTML body' do
      expect(mail.html_part.body.decoded).to include('April 05, 2026')
    end

    it 'includes the hotel name in the text body' do
      expect(mail.text_part.body.decoded).to include(hotel.name)
    end

    it 'includes the guest full name in the text body' do
      expect(mail.text_part.body.decoded).to include(guest.full_name)
    end

    it 'includes the room number in the text body' do
      expect(mail.text_part.body.decoded).to include(room.number)
    end

    it 'includes the check-in date in the text body' do
      expect(mail.text_part.body.decoded).to include('April 01, 2026')
    end

    it 'includes the check-out date in the text body' do
      expect(mail.text_part.body.decoded).to include('April 05, 2026')
    end
  end
end

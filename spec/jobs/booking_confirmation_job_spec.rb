# frozen_string_literal: true

require 'rails_helper'

RSpec.describe BookingConfirmationJob, type: :job do
  let(:hotel)   { create(:hotel) }
  let(:room)    { create(:room, :double, hotel: hotel) }
  let(:guest)   { create(:guest) }
  let(:booking) { create(:booking, hotel: hotel, room: room, guest: guest, status: :confirmed) }

  describe '#perform' do
    it 'calls BookingMailer.confirmation and delivers the email' do
      mail_double = instance_double(ActionMailer::MessageDelivery, deliver_now: true)
      allow(BookingMailer).to receive(:confirmation).with(anything).and_return(mail_double)

      described_class.new.perform(booking.id)

      expect(BookingMailer).to have_received(:confirmation)
      expect(mail_double).to have_received(:deliver_now)
    end

    it 'does nothing when the booking is not found' do
      allow(BookingMailer).to receive(:confirmation)

      expect { described_class.new.perform(0) }.not_to raise_error
      expect(BookingMailer).not_to have_received(:confirmation)
    end

    it 'is queued on the default queue' do
      expect(described_class.queue_name).to eq('default')
    end
  end
end

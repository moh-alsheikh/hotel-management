# frozen_string_literal: true

class ArrivalsController < ApplicationController
  def index
    authorize Booking, :index?
    @bookings = policy_scope(Booking)
      .status_confirmed
      .where(check_in: Date.today..7.days.from_now.to_date)
      .includes(:guest, :room)
      .order(:check_in)
    @bookings_by_date = @bookings.group_by(&:check_in)
  end
end

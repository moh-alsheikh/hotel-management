# frozen_string_literal: true

class DashboardController < ApplicationController
  def index
    authorize :dashboard, :show?
    @hotel = current_hotel
    @stats = {
      total_rooms:      @hotel&.rooms&.count || 0,
      available:        @hotel&.rooms&.status_available&.count || 0,
      occupied:         @hotel&.rooms&.status_occupied&.count || 0,
      cleaning:         @hotel&.rooms&.status_cleaning&.count || 0,
      maintenance:      @hotel&.rooms&.status_maintenance&.count || 0,
      today_arrivals:   @hotel&.bookings&.today_arrivals&.count || 0,
      today_departures: @hotel&.bookings&.today_departures&.count || 0,
      occupancy_rate:   @hotel&.current_occupancy_rate || 0.0
    }
    @recent_bookings    = policy_scope(Booking).recent.limit(10).includes(:guest, :room)
    @today_arrivals     = policy_scope(Booking).today_arrivals.includes(:guest, :room)
    @today_departures   = policy_scope(Booking).today_departures.includes(:guest, :room)
  end
end

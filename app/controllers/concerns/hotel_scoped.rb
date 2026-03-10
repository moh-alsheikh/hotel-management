# frozen_string_literal: true

# HotelScoped — include in any controller whose resources must be scoped to the
# hotel of the currently signed-in user.
#
# Usage:
#   class RoomsController < ApplicationController
#     include HotelScoped
#   end
#
# This sets @hotel before every action and provides a #hotel_scope helper that
# returns records filtered by the current hotel.
module HotelScoped
  extend ActiveSupport::Concern

  included do
    before_action :set_current_hotel
  end

  private

  # Assigns @hotel from the current user's associated hotel.
  def set_current_hotel
    @hotel = current_hotel
  end

  # Returns a scope filtered to the current hotel for the given model class.
  # Admin users receive an unscoped collection; all other roles are restricted
  # to their own hotel's records.
  #
  # Example:
  #   hotel_scope(Room)  # => Room.where(hotel_id: @hotel.id)  (non-admin)
  #   hotel_scope(Room)  # => Room.all                         (admin)
  def hotel_scope(model_class)
    if current_user&.admin?
      model_class.all
    else
      model_class.where(hotel_id: @hotel&.id)
    end
  end
end

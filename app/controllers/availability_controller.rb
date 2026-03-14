# frozen_string_literal: true

class AvailabilityController < ApplicationController
  include HotelScoped

  # This controller uses `authorize :availability` (symbol-based, no record) in
  # its index action, and queries via AvailabilityQuery rather than policy_scope.
  # Override the base after_action guards so Pundit verifies authorization but
  # does NOT require a policy_scope call on index.
  after_action :verify_authorized
  skip_after_action :verify_policy_scoped

  def index
    authorize :availability

    @check_in  = parse_date(params[:check_in],  default: Date.today)
    @check_out = parse_date(params[:check_out], default: Date.today + 1)
    @room_type = params[:room_type].presence

    @rooms = AvailabilityQuery.call(
      hotel:     current_hotel,
      check_in:  @check_in,
      check_out: @check_out,
      room_type: @room_type
    )

    respond_to do |format|
      format.html
      format.turbo_stream { render partial: "availability/rooms", locals: { rooms: @rooms } }
    end
  end

  private

  # Parses a date string from params, returning `default` on blank input or if
  # the string cannot be parsed (e.g. "2026-99-99" would raise ArgumentError).
  def parse_date(value, default:)
    return default if value.blank?

    Date.parse(value)
  rescue ArgumentError
    default
  end
end

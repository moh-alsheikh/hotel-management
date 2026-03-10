# frozen_string_literal: true

class BookingsController < ApplicationController
  include HotelScoped
  before_action :set_booking, only: [:show, :edit, :update, :destroy, :check_in, :check_out, :cancel]

  def index
    @bookings = policy_scope(Booking).includes(:room, :guest).recent
    @bookings = @bookings.where(status: params[:status]) if params[:status].present?
  end

  def show
    authorize @booking
  end

  def new
    @booking = Booking.new(hotel: current_hotel)
    @booking.check_in  = params[:check_in].present?  ? Date.parse(params[:check_in])  : Date.today
    @booking.check_out = params[:check_out].present? ? Date.parse(params[:check_out]) : Date.today + 1
    @rooms = current_hotel.rooms.available_for(@booking.check_in, @booking.check_out)
    @guests = policy_scope(Guest).order(:last_name)
    authorize @booking
  end

  def create
    @booking = current_hotel.bookings.build(booking_params)
    @booking.status = :confirmed
    authorize @booking
    if @booking.save
      redirect_to @booking, notice: "Booking created for #{@booking.guest.full_name}."
    else
      @rooms  = current_hotel.rooms.available_for(@booking.check_in, @booking.check_out)
      @guests = policy_scope(Guest).order(:last_name)
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    authorize @booking
  end

  def update
    authorize @booking
    if @booking.update(booking_params)
      redirect_to @booking, notice: "Booking updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def check_in
    authorize @booking
    if @booking.status_confirmed? && @booking.update(status: :checked_in)
      @booking.room.update(status: :occupied)
      redirect_to @booking, notice: "#{@booking.guest.full_name} checked in to Room #{@booking.room.number}."
    else
      redirect_to @booking, alert: "Cannot check in: booking must be in confirmed status."
    end
  end

  def check_out
    authorize @booking
    if @booking.status_checked_in? && @booking.update(status: :checked_out)
      @booking.room.update(status: :cleaning)
      redirect_to @booking, notice: "#{@booking.guest.full_name} checked out. Room #{@booking.room.number} queued for cleaning."
    else
      redirect_to @booking, alert: "Cannot check out: booking must be in checked_in status."
    end
  end

  def cancel
    authorize @booking
    if @booking.update(status: :cancelled)
      @booking.room.update(status: :available) if @booking.room.status_occupied?
      redirect_to @booking, notice: "Booking cancelled."
    else
      redirect_to @booking, alert: "Could not cancel booking."
    end
  end

  def destroy
    authorize @booking
    @booking.destroy
    redirect_to bookings_path, notice: "Booking deleted.", status: :see_other
  end

  private

  def set_booking
    @booking = policy_scope(Booking).find(params[:id])
  end

  def booking_params
    params.require(:booking).permit(:room_id, :guest_id, :check_in, :check_out, :guests_count, :status, :special_requests)
  end
end

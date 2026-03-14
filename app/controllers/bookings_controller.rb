# frozen_string_literal: true

class BookingsController < ApplicationController
  include HotelScoped
  before_action :set_booking, only: [:show, :edit, :update, :destroy, :check_in, :check_out, :cancel, :no_show, :statement]

  # TASK-010: filter support via chained scopes
  def index
    authorize Booking
    @bookings = policy_scope(Booking)
      .where(hotel: current_hotel)
      .then { |s| filter_bookings(s) }
      .includes(:guest, :room)
      .order(created_at: :desc)
  end

  def show
    authorize @booking
  end

  def new
    @booking = Booking.new(hotel: current_hotel)
    @booking.check_in  = params[:check_in].present?  ? Date.parse(params[:check_in])  : Date.today
    @booking.check_out = params[:check_out].present? ? Date.parse(params[:check_out]) : Date.today + 1
    @booking.room_id   = params[:room_id].to_i if params[:room_id].present?
    @rooms = current_hotel.rooms.available_for(@booking.check_in, @booking.check_out)
    @guests = policy_scope(Guest).order(:last_name)
    authorize @booking
  end

  # TASK-008: delegate to BookingCreator service
  def create
    authorize Booking.new(hotel: current_hotel)
    result = BookingCreator.call(
      params:       booking_params,
      hotel:        current_hotel,
      current_user: current_user
    )
    @booking = result[:booking]
    if result[:success]
      redirect_to @booking, notice: "Booking created for #{@booking.guest.full_name}."
    else
      @rooms  = AvailabilityQuery.call(hotel: current_hotel, check_in: @booking.check_in, check_out: @booking.check_out)
      @guests = current_hotel.guests.order(:last_name)
      render :new, status: :unprocessable_content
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
      BookingMailer.checkout_confirmation(@booking).deliver_later
      redirect_to @booking, notice: "#{@booking.guest.full_name} checked out. Room #{@booking.room.number} queued for cleaning."
    else
      redirect_to @booking, alert: "Cannot check out: booking must be in checked_in status."
    end
  end

  # TASK-009: accept cancellation_reason and enqueue cancellation job
  def cancel
    authorize @booking
    if @booking.update(status: :cancelled, cancellation_reason: params[:cancellation_reason])
      @booking.room.update(status: :available) if @booking.room.status_occupied?
      BookingCancellationJob.perform_later(@booking.id)
      redirect_to @booking, notice: "Booking has been cancelled."
    else
      redirect_to @booking, alert: @booking.errors.full_messages.to_sentence
    end
  end

  # TASK-009: mark a confirmed booking as no-show
  def no_show
    authorize @booking
    unless @booking.status_confirmed?
      redirect_to @booking, alert: "Only confirmed bookings can be marked as no-show."
      return
    end
    if @booking.update(status: :no_show)
      redirect_to @booking, notice: "Booking marked as no-show."
    else
      redirect_to @booking, alert: @booking.errors.full_messages.to_sentence
    end
  end

  def destroy
    authorize @booking
    @booking.destroy
    redirect_to bookings_path, notice: "Booking deleted.", status: :see_other
  end

  # GET /bookings/:id/statement
  def statement
    authorize @booking, :show?
    booking = Booking.includes(payments: :received_by, room: {}, guest: {}, hotel: {})
                     .find(@booking.id)
    pdf = BookingStatementPdf.new(booking: booking, hotel: booking.hotel)
    filename = "statement_booking_#{booking.id}.pdf"
    send_data pdf.render, filename: filename, type: "application/pdf", disposition: "attachment"
  end

  private

  def set_booking
    @booking = policy_scope(Booking).find(params[:id])
  end

  def booking_params
    params.require(:booking).permit(
      :room_id, :guest_id, :check_in, :check_out, :guests_count,
      :status, :special_requests, :deposit_required, :deposit_amount,
      :cancellation_reason
    )
  end

  # TASK-010: chain optional filters onto a Booking scope
  # rubocop:disable Metrics/MethodLength
  def filter_bookings(scope)
    scope = scope.where(status: params[:status])                               if params[:status].present?
    scope = scope.where(guest_id: params[:guest_id])                           if params[:guest_id].present?
    scope = scope.where("check_in >= ?", params[:check_in_from])               if params[:check_in_from].present?
    scope = scope.where("check_in <= ?", params[:check_in_to])                 if params[:check_in_to].present?
    scope = scope.joins(:room).where(rooms: { room_type: params[:room_type] }) if params[:room_type].present?
    scope
  end
  # rubocop:enable Metrics/MethodLength
end

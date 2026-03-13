# frozen_string_literal: true

class RoomsController < ApplicationController
  include HotelScoped
  before_action :set_room, only: [:show, :edit, :update, :destroy, :update_status]

  after_action :verify_authorized,    unless: -> { action_name.in?(%w[index grid]) }
  after_action :verify_policy_scoped, unless: -> { !action_name.in?(%w[index grid]) }

  def index
    @rooms = policy_scope(Room).where(hotel: current_hotel).includes(:bookings).order(:floor, :number)
    @rooms_by_status = @rooms.group_by(&:status)
  end

  def grid
    @rooms = policy_scope(Room).where(hotel: current_hotel).includes(bookings: :guest).order(:floor, :number)
    @rooms_by_floor = @rooms.group_by(&:floor)
    @rooms_by_status = @rooms.group_by(&:status)
  end

  def show
    authorize @room
  end

  def new
    @room = current_hotel.rooms.build
    authorize @room
  end

  def create
    @room = current_hotel.rooms.build(room_params)
    authorize @room
    if @room.save
      redirect_to rooms_path, notice: "Room #{@room.number} created successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    authorize @room
  end

  def update
    authorize @room
    if @room.update(room_params)
      respond_to do |format|
        format.html { redirect_to rooms_path, notice: "Room #{@room.number} updated." }
        format.turbo_stream
      end
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    authorize @room
    @room.destroy
    redirect_to rooms_path, notice: "Room deleted.", status: :see_other
  end

  def update_status
    authorize @room, :update_status?
    new_status = params[:status]

    # 'occupied' is a system-only status set automatically via the check-in flow
    # (BookingsController#check_in). No user role may set it manually.
    if new_status == "occupied"
      return redirect_to rooms_path, alert: "Room status cannot be set to occupied manually. Use the check-in flow."
    end

    # Housekeeping may not update rooms that are currently occupied.
    if current_user.housekeeping? && @room.status_occupied?
      return redirect_to rooms_path, alert: "Occupied rooms cannot be updated by housekeeping."
    end

    if Room.statuses.key?(new_status) && @room.update(status: new_status)
      respond_to do |format|
        format.html { redirect_to rooms_path, notice: "Room #{@room.number} status updated to #{new_status}." }
        format.turbo_stream
      end
    else
      redirect_to rooms_path, alert: "Could not update room status."
    end
  end

  private

  def set_room
    @room = policy_scope(Room).find(params[:id])
  end

  def room_params
    params.require(:room).permit(:number, :floor, :room_type, :capacity, :price_per_night, :status, amenities: {})
  end
end

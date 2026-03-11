# frozen_string_literal: true

class GuestsController < ApplicationController
  before_action :set_guest, only: [:show, :edit, :update, :destroy]

  def index
    authorize Guest
    @guests = policy_scope(Guest).order(:last_name, :first_name)
    @guests = @guests.search(params[:q]) if params[:q].present?
  end

  def show
    authorize @guest
    @bookings = @guest.bookings.recent.includes(:room, :hotel).limit(20)
  end

  def new
    @guest = Guest.new
    authorize @guest
  end

  def create
    @guest = Guest.new(guest_params)
    authorize @guest
    if @guest.save
      redirect_to @guest, notice: "#{@guest.full_name} registered successfully."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    authorize @guest
  end

  def update
    authorize @guest
    if @guest.update(guest_params)
      redirect_to @guest, notice: "#{@guest.full_name} updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    authorize @guest
    @guest.destroy
    redirect_to guests_path, notice: "Guest record deleted.", status: :see_other
  end

  private

  def set_guest
    @guest = policy_scope(Guest).find(params[:id])
  end

  def guest_params
    params.require(:guest).permit(:first_name, :last_name, :email, :phone, :id_type, :id_number, :notes)
  end
end

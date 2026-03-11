# frozen_string_literal: true

class BookingPolicy < ApplicationPolicy
  # Admins and receptionists can list all bookings.
  def index?
    admin? || receptionist?
  end

  # Admins and receptionists can view any booking.
  # A guest may view their own booking record.
  def show?
    admin? || receptionist? || guest_owns_record?
  end

  def create?
    admin? || receptionist?
  end

  def update?
    admin? || receptionist?
  end

  # Front-desk actions available to admins and receptionists.
  def check_in?
    admin? || receptionist?
  end

  def check_out?
    admin? || receptionist?
  end

  def cancel?
    admin? || receptionist?
  end

  # TASK-009: no_show follows the same front-desk access pattern.
  def no_show?
    admin? || receptionist?
  end

  # Only admins may hard-delete a booking record.
  def destroy?
    admin?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      if user.admin?
        scope.all
      elsif user.guest?
        scope.joins(:guest).where(guests: { email: user.email })
      else
        scope.where(hotel_id: user.hotel_id)
      end
    end
  end

  private

  # Returns true when the current user's email matches the booking's guest email.
  # Guest and User are separate models; ownership is established via email.
  def guest_owns_record?
    user.guest? && record.guest.email == user.email
  end
end

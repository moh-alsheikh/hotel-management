# frozen_string_literal: true

class BookingPolicy < ApplicationPolicy
  # Admin, manager, and receptionist can list all bookings.
  def index?
    managing_staff?
  end

  # Admin, manager, and receptionist can view any booking.
  # A guest may view their own booking record.
  def show?
    managing_staff? || guest_owns_record?
  end

  def create?
    managing_staff?
  end

  def update?
    managing_staff?
  end

  # Front-desk lifecycle actions available to admin, manager, and receptionist.
  def check_in?
    managing_staff?
  end

  def check_out?
    managing_staff?
  end

  def cancel?
    managing_staff?
  end

  def no_show?
    managing_staff?
  end

  # Only admins may hard-delete a booking record.
  def destroy?
    admin?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      if user.admin? || user.manager?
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

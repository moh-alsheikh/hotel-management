# frozen_string_literal: true

class RoomPolicy < ApplicationPolicy
  # Admin, receptionist, and housekeeping can view room listings.
  def index?
    admin? || receptionist? || housekeeping?
  end

  def show?
    admin? || receptionist? || housekeeping?
  end

  # Only admins may create, update, or destroy rooms.
  def create?
    admin?
  end

  def update?
    admin?
  end

  def destroy?
    admin?
  end

  # Updating a room's housekeeping/availability status is allowed for
  # admin, receptionist, and housekeeping staff.
  def update_status?
    admin? || receptionist? || housekeeping?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      if user.admin?
        scope.all
      else
        scope.where(hotel_id: user.hotel_id)
      end
    end
  end
end

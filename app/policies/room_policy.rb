# frozen_string_literal: true

class RoomPolicy < ApplicationPolicy
  # Admin, manager, receptionist, and housekeeping can view room listings.
  def index?
    admin? || manager? || receptionist? || housekeeping?
  end

  def show?
    admin? || manager? || receptionist? || housekeeping?
  end

  # Admins and managers may create, update, or destroy rooms.
  # Receptionists and housekeeping are read-only for room records.
  def create?
    admin? || manager?
  end

  def update?
    admin? || manager?
  end

  def destroy?
    admin?
  end

  # Updating a room's housekeeping/availability status is allowed for
  # admin, manager, receptionist, and housekeeping staff.
  def update_status?
    admin? || manager? || receptionist? || housekeeping?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      if user.admin? || user.manager?
        scope.all
      else
        scope.where(hotel_id: user.hotel_id)
      end
    end
  end
end

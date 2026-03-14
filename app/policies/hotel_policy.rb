# frozen_string_literal: true

class HotelPolicy < ApplicationPolicy
  # Admins and managers may list and view hotel records.
  def index?
    admin? || manager?
  end

  def show?
    admin? || manager?
  end

  # Only admins may create, modify, or remove hotel records.
  def create?
    admin?
  end

  def update?
    admin?
  end

  def destroy?
    admin?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      if user.admin? || user.manager?
        scope.all
      else
        scope.where(id: user.hotel_id)
      end
    end
  end
end

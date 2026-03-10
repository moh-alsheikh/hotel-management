# frozen_string_literal: true

class HotelPolicy < ApplicationPolicy
  # Only admins may list or view hotel records.
  def index?
    admin?
  end

  def show?
    admin?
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
      if user.admin?
        scope.all
      else
        scope.where(id: user.hotel_id)
      end
    end
  end
end

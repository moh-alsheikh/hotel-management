# frozen_string_literal: true

class StaffPolicy < ApplicationPolicy
  # Only admins may list all staff members.
  def index?
    admin?
  end

  # Only admins may invite new staff members.
  def new?
    admin?
  end

  def create?
    admin?
  end

  # Only admins may view the edit form for a staff member's role.
  def edit?
    admin?
  end

  # Only admins may update a staff member's role.
  def update?
    admin?
  end

  class Scope < ApplicationPolicy::Scope
    # Admins see all non-guest users; everyone else sees nothing.
    def resolve
      return scope.none unless user.admin?

      scope.staff
    end
  end
end

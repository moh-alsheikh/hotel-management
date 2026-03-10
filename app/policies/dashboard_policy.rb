# frozen_string_literal: true

class DashboardPolicy < ApplicationPolicy
  # Only admin and receptionist roles may access the dashboard.
  # Housekeeping and guest roles are excluded.
  def show?
    admin? || receptionist?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.all
    end
  end
end

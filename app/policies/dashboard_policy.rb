# frozen_string_literal: true

class DashboardPolicy < ApplicationPolicy
  # Admin, manager, and receptionist may access the operations dashboard.
  # Housekeeping and guest roles are excluded — they have dedicated views.
  def show?
    managing_staff?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.all
    end
  end
end

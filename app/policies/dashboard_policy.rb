# frozen_string_literal: true

class DashboardPolicy < ApplicationPolicy
  # All staff roles may access the dashboard. Guests are excluded.
  def show?
    managing_staff? || housekeeping?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.all
    end
  end
end

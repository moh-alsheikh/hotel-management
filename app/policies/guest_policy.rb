# frozen_string_literal: true

class GuestPolicy < ApplicationPolicy
  # Admin, manager, and receptionist manage guest profiles.
  # Housekeeping has no access to guest CRM records.
  def index?
    managing_staff?
  end

  def show?
    managing_staff?
  end

  def create?
    managing_staff?
  end

  def update?
    managing_staff?
  end

  # Only admins may permanently delete guest records.
  def destroy?
    admin?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      # Guest-role users must never see the guest directory — return nothing.
      # Admin/manager/receptionist see all guest records (guests are hotel-global).
      return scope.none if user.guest? || user.housekeeping?

      scope.all
    end
  end
end

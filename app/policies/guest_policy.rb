# frozen_string_literal: true

class GuestPolicy < ApplicationPolicy
  # Admins and receptionists manage guest profiles.
  def index?
    admin? || receptionist?
  end

  def show?
    admin? || receptionist?
  end

  def create?
    admin? || receptionist?
  end

  def update?
    admin? || receptionist?
  end

  # Only admins may permanently delete guest records.
  def destroy?
    admin?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      # Guest-role users must never see the guest directory — return nothing.
      # Admin/receptionist see all guest records (guests are hotel-global, not scoped).
      return scope.none if user.guest?

      scope.all
    end
  end
end

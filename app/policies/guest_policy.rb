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
      # Guests are global records (not hotel-scoped) — all authorised staff see all guests.
      scope.all
    end
  end
end

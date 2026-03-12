# frozen_string_literal: true

# Base Pundit policy — all policies inherit from this class.
# Default stance: deny everything. Subclasses opt-in to permissions explicitly.
class ApplicationPolicy
  attr_reader :user, :record

  def initialize(user, record)
    @user   = user
    @record = record
  end

  def index?
    false
  end

  def show?
    false
  end

  def create?
    false
  end

  def new?
    create?
  end

  def update?
    false
  end

  def edit?
    update?
  end

  def destroy?
    false
  end

  # ---------------------------------------------------------------------------
  # Base Scope
  # ---------------------------------------------------------------------------
  class Scope
    def initialize(user, scope)
      @user  = user
      @scope = scope
    end

    def resolve
      raise NotImplementedError, "You must define #resolve in #{self.class}"
    end

    private

    attr_reader :user, :scope
  end

  private

  # True when the current user has the admin role.
  def admin?
    user.admin?
  end

  # True when the current user has the manager role.
  def manager?
    user.manager?
  end

  # True when the current user is a receptionist.
  def receptionist?
    user.receptionist?
  end

  # True when the current user is housekeeping staff.
  def housekeeping?
    user.housekeeping?
  end

  # True for any staff role that can manage bookings and guests.
  def managing_staff?
    admin? || manager? || receptionist?
  end
end

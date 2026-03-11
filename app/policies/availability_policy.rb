# frozen_string_literal: true

# AvailabilityPolicy
# ------------------
# Governs access to the availability search feature. Any staff role that
# needs to check or assign rooms is permitted — admin, receptionist, and
# housekeeping. No Scope class is required because AvailabilityController
# uses AvailabilityQuery directly rather than policy_scope.
class AvailabilityPolicy < ApplicationPolicy
  def index?
    user.admin? || user.receptionist? || user.housekeeping?
  end
end

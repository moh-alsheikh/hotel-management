# frozen_string_literal: true

class AddRoleCheckConstraintToUsers < ActiveRecord::Migration[8.0]
  VALID_ROLES = %w[admin manager receptionist housekeeping guest].freeze

  def up
    # Add a DB-level check constraint so the role column only accepts known values.
    # Mirrors the pattern used for booking status and room status columns.
    add_check_constraint(
      :users,
      "role::text = ANY (ARRAY[#{VALID_ROLES.map { |r| "'#{r}'" }.join(', ')}]::text[])",
      name: "check_user_role_valid"
    )
  end

  def down
    remove_check_constraint :users, name: "check_user_role_valid"
  end
end

# frozen_string_literal: true

class StaffController < ApplicationController
  before_action :set_staff_member, only: [:edit, :update]

  # GET /staff
  # Lists all non-guest users. Scoped via StaffPolicy::Scope.
  def index
    authorize User, policy_class: StaffPolicy
    @staff = policy_scope(User, policy_scope_class: StaffPolicy::Scope)
               .includes(:hotel)
               .order(:role, :last_name, :first_name)
  end

  # GET /staff/:id/edit
  def edit
    authorize @staff_member, policy_class: StaffPolicy
  end

  # PATCH /staff/:id
  def update
    authorize @staff_member, policy_class: StaffPolicy
    if @staff_member.update(staff_params)
      redirect_to staff_index_path, notice: "#{@staff_member.full_name}'s role updated to #{@staff_member.role}."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  # Fetch the target user from the full non-guest scope so that admins can
  # reach any staff member, but the record is still gated via policy_scope.
  def set_staff_member
    @staff_member = policy_scope(User, policy_scope_class: StaffPolicy::Scope).find(params[:id])
  end

  # Only permit the role attribute — no other user attributes may be mass-assigned
  # through this controller.
  def staff_params
    params.require(:user).permit(:role)
  end
end

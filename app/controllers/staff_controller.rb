# frozen_string_literal: true

class StaffController < ApplicationController
  before_action :set_staff_member, only: [:edit, :update]

  # GET /staff
  def index
    authorize User, policy_class: StaffPolicy
    @staff = policy_scope(User, policy_scope_class: StaffPolicy::Scope)
               .includes(:hotel)
               .order(:role, :last_name, :first_name)
  end

  # GET /staff/new
  def new
    authorize User, policy_class: StaffPolicy
    @staff_member = User.new
  end

  # POST /staff
  def create
    authorize User, policy_class: StaffPolicy
    @staff_member = User.new(new_staff_params)
    @staff_member.role ||= :receptionist
    if @staff_member.save
      redirect_to staff_index_path, notice: "#{@staff_member.full_name} was added as #{@staff_member.role}."
    else
      render :new, status: :unprocessable_entity
    end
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

  def set_staff_member
    @staff_member = policy_scope(User, policy_scope_class: StaffPolicy::Scope).find(params[:id])
  end

  # Params for creating a new staff member (includes credentials + role).
  # :role and :hotel_id are intentionally permitted here — this action is
  # restricted to admins only via StaffPolicy#create? (Pundit).
  # brakeman:ignore:MassAssignment
  def new_staff_params
    params.require(:user).permit(:first_name, :last_name, :email, :password, :password_confirmation, :role, :hotel_id)
  end

  # Params for updating an existing staff member (role only).
  # :role is intentionally permitted — restricted to admins via StaffPolicy#update?.
  # brakeman:ignore:MassAssignment
  def staff_params
    params.require(:user).permit(:role)
  end
end

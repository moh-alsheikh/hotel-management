# frozen_string_literal: true

class ApplicationController < ActionController::Base
  include Pundit::Authorization

  # Only allow modern browsers supporting webp images, web push, badges, import maps,
  # CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Require authentication for every action in the application.
  before_action :authenticate_user!

  # Ensure every non-index action calls `authorize` (Pundit guard).
  # Skip for Devise controllers which manage their own auth flow.
  after_action :verify_authorized, except: :index, unless: :devise_controller?

  # Ensure every index action calls `policy_scope` (Pundit guard).
  after_action :verify_policy_scoped, only: :index, unless: :devise_controller?

  # ---------------------------------------------------------------------------
  # Error handling
  # ---------------------------------------------------------------------------
  rescue_from Pundit::NotAuthorizedError, with: :handle_not_authorized

  # ---------------------------------------------------------------------------
  # Helpers exposed to views
  # ---------------------------------------------------------------------------
  helper_method :current_hotel

  private

  # Returns the hotel associated with the currently signed-in user.
  def current_hotel
    current_user&.hotel
  end

  # Pundit uses this method to retrieve the current user for policy checks.
  def pundit_user
    current_user
  end

  # Redirect back (or to root) with a flash alert when authorisation fails.
  def handle_not_authorized
    flash[:alert] = 'You are not authorized to perform this action.'
    redirect_back(fallback_location: root_path)
  end
end

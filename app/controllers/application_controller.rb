# frozen_string_literal: true

class ApplicationController < ActionController::Base
  include Pundit::Authorization

  # Only allow modern browsers supporting webp images, web push, badges, import maps,
  # CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Require authentication for every action in the application.
  before_action :authenticate_user!

  # Pundit guards — avoid `only:/except:` options on inherited callbacks.
  # Rails 7.1 raises at load time if a listed action doesn't exist on a
  # subclass (e.g. Devise controllers). Use runtime `unless:` guards instead.
  after_action :verify_authorized,    unless: :skip_verify_authorized?
  after_action :verify_policy_scoped, unless: :skip_policy_scope_check?

  # ---------------------------------------------------------------------------
  # Error handling
  # ---------------------------------------------------------------------------
  rescue_from Pundit::NotAuthorizedError, with: :handle_not_authorized

  # ---------------------------------------------------------------------------
  # Helpers exposed to views
  # ---------------------------------------------------------------------------
  helper_method :current_hotel

  private

  def skip_verify_authorized?
    devise_controller? || action_name == 'index'
  end

  def skip_policy_scope_check?
    devise_controller? || action_name != 'index'
  end

  # Returns the hotel associated with the currently signed-in user.
  def current_hotel
    current_user&.hotel
  end

  # Pundit uses this method to retrieve the current user for policy checks.
  def pundit_user
    current_user
  end

  # Redirect guests to availability after sign-in; everyone else to the dashboard.
  def after_sign_in_path_for(resource)
    resource.guest? ? availability_path : root_path
  end

  # Redirect back with a flash alert when authorisation fails.
  # Guests fall back to availability (not root) to avoid a redirect loop
  # since the dashboard is staff-only.
  def handle_not_authorized
    flash[:alert] = 'You are not authorized to perform this action.'
    fallback = current_user&.guest? ? availability_path : root_path
    redirect_back(fallback_location: fallback)
  end
end

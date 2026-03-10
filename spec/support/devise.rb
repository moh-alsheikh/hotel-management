# frozen_string_literal: true

RSpec.configure do |config|
  # Ensure Devise route mappings are registered before any spec runs sign_in
  config.before(:suite) { Rails.application.reload_routes! }

  config.include Devise::Test::ControllerHelpers, type: :controller
  config.include Devise::Test::IntegrationHelpers, type: :request
  config.include Devise::Test::IntegrationHelpers, type: :system
  config.include Warden::Test::Helpers

  config.before { Warden.test_mode! }
  config.after  { Warden.test_reset! }
end

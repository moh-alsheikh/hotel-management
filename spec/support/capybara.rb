# frozen_string_literal: true

require 'capybara/rspec'
require 'selenium-webdriver'

# ---------------------------------------------------------------------------
# Capybara driver
# ---------------------------------------------------------------------------
# Use headless Chrome for all system specs.
# selenium-webdriver 4+ ships selenium-manager which auto-downloads chromedriver.
Capybara.register_driver :headless_chrome do |app|
  options = Selenium::WebDriver::Chrome::Options.new
  options.add_argument('--headless=new')
  options.add_argument('--no-sandbox')
  options.add_argument('--disable-dev-shm-usage')
  options.add_argument('--disable-gpu')
  options.add_argument('--window-size=1400,900')

  Capybara::Selenium::Driver.new(app, browser: :chrome, options: options)
end

Capybara.default_driver    = :rack_test        # fast default for non-system specs
Capybara.javascript_driver = :headless_chrome

RSpec.configure do |config|
  config.before(:each, type: :system) do
    driven_by :headless_chrome
  end

  # ---------------------------------------------------------------------------
  # DatabaseCleaner — replaces use_transactional_fixtures = false
  # ---------------------------------------------------------------------------
  # System specs: truncation (real browser uses a separate DB connection)
  # All other specs: transaction (fast, rolled back after each example)
  config.before(:suite) do
    DatabaseCleaner.clean_with(:truncation)
  end

  config.before(:each) do |example|
    if example.metadata[:type] == :system
      DatabaseCleaner.strategy = :truncation
    else
      DatabaseCleaner.strategy = :transaction
    end
    DatabaseCleaner.start
  end

  config.after(:each) do
    DatabaseCleaner.clean
  end
end

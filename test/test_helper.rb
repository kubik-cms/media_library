# frozen_string_literal: true

# Configure Rails Environment
ENV["RAILS_ENV"] ||= "test"
require "warning"
require "devise"
require "pry"

require_relative "../test/dummy/config/environment"
ActiveRecord::Migrator.migrations_paths = [File.expand_path("../test/dummy/db/migrate", __dir__)]
ActiveRecord::Migrator.migrations_paths << File.expand_path("../db/migrate", __dir__)
require "rails/test_help"
require "minitest/mock"
require "capybara/rails"
require "capybara/minitest"
require "capybara/minitest/spec"
require "active_support/testing/setup_and_teardown"

# Load fixtures from the engine (Rails 8 uses fixture_paths, not fixture_path)
engine_fixtures = File.expand_path("fixtures", __dir__)
ActiveSupport::TestCase.fixture_paths = [engine_fixtures]
ActionDispatch::IntegrationTest.fixture_paths = ActiveSupport::TestCase.fixture_paths
ActiveSupport::TestCase.file_fixture_path = File.join(engine_fixtures, "files")
ActiveSupport::TestCase.set_fixture_class(kubik_media_uploads: Kubik::MediaUpload)

module KubikMediaLibrary
  module TestFileFixtures
    module_function

    def test_cover_jpeg_path
      File.join(ActiveSupport::TestCase.file_fixture_path, "test_cover.jpg")
    end

    def ensure_test_cover_jpeg!
      return if File.exist?(test_cover_jpeg_path)

      require "mini_magick"
      MiniMagick::Tool::Convert.new do |convert|
        convert << "xc:white"
        convert.resize "100x100!"
        convert << test_cover_jpeg_path
      end
    end

    def open_test_cover_jpeg
      ensure_test_cover_jpeg!
      File.open(test_cover_jpeg_path, "rb")
    end
  end
end

ActiveSupport::TestCase.setup do
  KubikMediaLibrary::TestFileFixtures.ensure_test_cover_jpeg!
end
Gem.path.each do |path|
  Warning.ignore(//, path)
end
Capybara.register_driver :selenium_chrome do |app|
  options = Selenium::WebDriver::Chrome::Options.new(args: %w[
    headless no-sandbox disable-gpu window-size=1920x1080
  ])

  driver_options = { browser: :chrome, options: options }
  unless ENV["SELENIUM_HOST"].nil?
    driver_options[:browser] = :remote
    driver_options[:url] = "http://#{ENV['SELENIUM_HOST']}:4444/wd/hub"
  end

  Capybara::Selenium::Driver.new(app, **driver_options)
end

Capybara.server = :puma, { Silent: true }
Capybara.javascript_driver = :selenium_chrome
Capybara.save_path = "#{ Rails.root }/tmp/screenshots/"

Capybara.raise_server_errors = false
Capybara.default_max_wait_time = 10
Capybara.asset_host = 'http://localhost:3000'
Capybara.configure do |config|
  config.match = :prefer_exact
  config.ignore_hidden_elements = false
  config.visible_text_only = true
  # accept clicking of associated label for checkboxes/radio buttons (css psuedo elements)
  config.automatic_label_click = true
end
Capybara.always_include_port = true

Warden.test_mode!

module ActionDispatch
  class IntegrationTest
    # Make the Capybara DSL available in all integration tests
    include Capybara::DSL
    # Make `assert_*` methods behave like Minitest assertions
    include Capybara::Minitest::Assertions

    # Reset sessions and driver between tests
    teardown do
      Capybara.reset_sessions!
      Capybara.use_default_driver
      Warden.test_reset!
    end
  end
end

module ActiveSupport
  class TestCase
    fixtures :all
    include Devise::Test::IntegrationHelpers
    include Warden::Test::Helpers

    def log_in(user)
      if integration_test?
        login_as(user, scope: :user)
      else
        sign_in(user)
      end
    end
  end
end

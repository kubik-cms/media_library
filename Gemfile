# frozen_string_literal: true

source "https://rubygems.org"

# Default gems extracted from the standard library in Ruby 4.0+.
gem "benchmark"
gem "ostruct"

# Specify your gem's dependencies in kubik_previewable.gemspec
gemspec

gem "rake", "~> 13.0"
gem "minitest", "~> 5.0"
gem "rubocop", "~> 1.7"
# Rails 8+ removed ActiveSupport::Deprecation.silence; formtastic 4.x breaks admin forms.
gem "formtastic", ">= 6.0"

gem 'kubik_styles_base', github: 'primate-inc/kubik_styles_base', branch: 'main'
gem 'active_admin_kubik', git: 'https://github.com/primate-inc/active_admin_kubik_theme.git', branch: 'master'
gem 'kubik_interface_elements', git: 'https://github.com/kubik-cms/kubik_interface_elements.git', branch: 'master'

group :development do
  gem "bundler-audit", require: false
  gem "devise"
  gem "pry"
  gem "rails"
end

gem "minitest-rails"
gem "minitest-rails-capybara"
gem "puma"
gem "sprockets-rails"
gem "sassc-rails"
gem "selenium-webdriver"
gem "turbo-rails"

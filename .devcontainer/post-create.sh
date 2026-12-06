#!/usr/bin/env bash
set -euo pipefail

cd /kubik_media_library

git config --global --add safe.directory /kubik_media_library 2>/dev/null || true

echo "Ruby $(ruby -v)"
echo "Installing gem dependencies..."
bundle config set --local path "${BUNDLE_PATH:-/usr/local/bundle}"
bundle update --bundler
bundle check || bundle install

if [[ -d test/dummy ]]; then
  echo "Preparing test database (test/dummy)..."
  (
    cd test/dummy
    bundle exec rails db:prepare
  ) || (
    cd test/dummy
    bundle exec rake db:create db:migrate
  ) || true
fi

echo "Dev container ready."
echo "  Run tests: bundle exec rake"
echo "  Sample app: http://localhost:3000 (active_admin_sample service)"
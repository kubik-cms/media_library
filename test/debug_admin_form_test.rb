# frozen_string_literal: true

require "test_helper"

class DebugAdminFormTest < ActionDispatch::IntegrationTest
  test "dump upload field ids" do
    login_as admin_users(:admin), scope: :admin_user
    visit edit_admin_example_path(examples(:example_1))

    assert_equal 200, page.status_code, page.body[0..2000]
    upload_ids = page.html.scan(/id="[^"]*upload[^"]*"/i)
    assert upload_ids.any?, "no upload ids found in:\n#{page.html[0..4000]}"
  end
end
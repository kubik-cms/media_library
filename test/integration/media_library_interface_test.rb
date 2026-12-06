# frozen_string_literal: true

require "test_helper"

class BlogTest < ActionDispatch::IntegrationTest
  setup do
    login_as admin_users(:admin), scope: :admin_user
  end

  test "edit example has appropraite inputs" do
    visit edit_admin_example_path(examples(:example_1))
    assert_selector "#example_upload_input[data-controller='image_selector']", visible: true, wait: 2
    assert_selector(
      "#example_upload_input[data-image_selector-related-media-value='{\"id\":null,\"thumb\":null,\"kubik_media_upload_id\":null}']"
    )
  end
end

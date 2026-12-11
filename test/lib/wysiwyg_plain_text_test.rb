# frozen_string_literal: true

require "test_helper"

class KubikMediaLibraryWysiwygPlainTextTest < ActiveSupport::TestCase
  test "empty editor payload is blank display text" do
    payload = '{"time":1,"blocks":[],"version":"2.27.2"}'
    assert_nil KubikMediaLibrary::WysiwygPlainText.display_text(payload)
    assert KubikMediaLibrary::WysiwygPlainText.empty_payload?(payload)
  end

  test "paragraph editor payload extracts plain text" do
    payload = {
      "blocks" => [{ "type" => "paragraph", "data" => { "text" => "Summer <strong>hero</strong>" } }]
    }.to_json

    assert_equal "Summer hero", KubikMediaLibrary::WysiwygPlainText.display_text(payload)
  end

  test "strip_empty_wysiwyg_fields removes empty editor blobs" do
    incoming = {
      "img_title" => '{"time":1,"blocks":[],"version":"2.27.2"}',
      "alt_text" => "Real alt"
    }

    stripped = KubikMediaLibrary::WysiwygPlainText.strip_empty_wysiwyg_fields!(incoming)
    assert_nil stripped["img_title"]
    assert_equal "Real alt", stripped["alt_text"]
  end
end
# frozen_string_literal: true

require "test_helper"

class GalleryBroadcasterTest < ActiveSupport::TestCase
  test "broadcasts turbo stream to kubik_media_gallery" do
    upload = kubik_media_uploads(:image_example)
    broadcasts = []

    Turbo::StreamsChannel.stub(:broadcast_stream_to, lambda { |stream, **_kwargs|
      broadcasts << stream
    }) do
      KubikMediaLibrary::GalleryBroadcaster.broadcast!(upload)
    end

    assert_includes broadcasts, "kubik_media_gallery"
  end
end
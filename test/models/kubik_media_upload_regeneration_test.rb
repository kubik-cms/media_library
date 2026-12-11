# frozen_string_literal: true

require "test_helper"

class KubikMediaUploadRegenerationTest < ActiveSupport::TestCase
  test "regenerate_crops_from_optimised! removes crops and restarts thumbnail pipeline" do
    upload = Kubik::MediaUpload.new(aasm_state: "ready", image_data: { "id" => "mediaupload/1/image/x.jpg" })
    removed = []
    upload.define_singleton_method(:image_attacher) do
      derivatives = { original: true, optimised: true, landscape_800: true, landscape_800_webp: true }
      Object.new.tap do |attacher|
        attacher.define_singleton_method(:derivatives) { derivatives }
        attacher.define_singleton_method(:remove_derivative) do |key, delete:|
          removed << [key, delete]
          derivatives.delete(key)
        end
        attacher.define_singleton_method(:atomic_persist) { true }
      end
    end
    upload.define_singleton_method(:update_column) { |*_args| true }
    upload.define_singleton_method(:optimised_master_ready?) { true }
    upload.define_singleton_method(:may_create_thumbnails?) { true }
    queued = false
    upload.define_singleton_method(:create_thumbnails!) { queued = true }

    assert upload.regenerate_crops_from_optimised!
    assert queued
    assert_equal %i[landscape_800 landscape_800_webp], removed.map(&:first)
    assert removed.all? { |(_, delete)| delete }
  end

  test "swap_image! clears derivatives assigns file and resets pipeline state" do
    upload = Kubik::MediaUpload.new(aasm_state: "ready", image_data: { "id" => "mediaupload/1/image/x.jpg" })
    removed = []
    upload.define_singleton_method(:image_attacher) do
      derivatives = { original: true, optimised: true, landscape_800: true }
      Object.new.tap do |attacher|
        attacher.define_singleton_method(:derivatives) { derivatives.dup }
        attacher.define_singleton_method(:remove_derivative) do |key, delete:|
          removed << key
          derivatives.delete(key)
        end
        attacher.define_singleton_method(:atomic_persist) { true }
      end
    end
    assigned = nil
    upload.define_singleton_method(:image=) { |file| assigned = file }
    upload.define_singleton_method(:save) { true }

    file = StringIO.new("fake")
    assert upload.swap_image!(file)
    assert_equal file, assigned
    assert_equal "uploaded", upload.aasm_state
    assert_equal %i[original optimised landscape_800], removed
  end

  test "regenerate_crops_from_optimised! is false without optimised master" do
    upload = Kubik::MediaUpload.new(aasm_state: "ready", image_data: { "id" => "x" })
    upload.define_singleton_method(:optimised_master_ready?) { false }

    refute upload.regenerate_crops_from_optimised!
  end
end
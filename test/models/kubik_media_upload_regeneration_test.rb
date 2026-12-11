# frozen_string_literal: true

require "test_helper"

class KubikMediaUploadRegenerationTest < ActiveSupport::TestCase
  test "regenerate_derivatives! reloads and runs process from ready state" do
    upload = Kubik::MediaUpload.new(aasm_state: "ready", image_data: { "id" => "mediaupload/1/image/x.jpg" })
    upload.define_singleton_method(:image_attacher) do
      derivatives = { original: true, optimised: true, landscape_800: true }
      Object.new.tap do |attacher|
        attacher.define_singleton_method(:derivatives) { derivatives }
        attacher.define_singleton_method(:remove_derivative) { |key, delete:| derivatives.delete(key) }
        attacher.define_singleton_method(:atomic_persist) { true }
      end
    end
    reload_state = { count: 0 }
    upload.define_singleton_method(:reload) do
      reload_state[:count] += 1
      self
    end
    upload.define_singleton_method(:update_column) do |name, value|
      self.aasm_state = value.to_s if name.to_sym == :aasm_state
      true
    end
    processed = false
    upload.define_singleton_method(:process!) { processed = true }

    assert upload.regenerate_derivatives!
    assert processed
    assert_equal 1, reload_state[:count]
    assert_equal "uploaded", upload.aasm_state
  end

  test "regenerate_derivatives! is false when process cannot run" do
    upload = Kubik::MediaUpload.new(aasm_state: "ready", image_data: { "id" => "x" })
    upload.define_singleton_method(:image_attacher) do
      Object.new.tap do |attacher|
        attacher.define_singleton_method(:derivatives) { {} }
        attacher.define_singleton_method(:remove_derivative) { |*_args| nil }
        attacher.define_singleton_method(:atomic_persist) { true }
      end
    end
    upload.define_singleton_method(:update_column) { |*_args| true }
    upload.define_singleton_method(:reload) { self }
    upload.define_singleton_method(:may_process?) { false }

    refute upload.regenerate_derivatives!
  end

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
    upload.define_singleton_method(:reload) { self }
    upload.define_singleton_method(:sync_optimised_derivative_from_disk!) { nil }
    upload.define_singleton_method(:optimised_master_ready?) { true }
    upload.define_singleton_method(:may_create_thumbnails?) { true }
    queued = false
    upload.define_singleton_method(:create_thumbnails!) { queued = true }

    assert upload.regenerate_crops_from_optimised!
    assert queued
    assert_equal %i[landscape_800 landscape_800_webp], removed.map(&:first)
    assert removed.all? { |(_, delete)| delete }
  end

  test "regenerate_crops_from_optimised! queues resize jobs when thumbnails already exist" do
    upload = Kubik::MediaUpload.new(aasm_state: "resizing", image_data: { "id" => "mediaupload/1/image/x.jpg" })
    states = []
    upload.define_singleton_method(:image_attacher) do
      derivatives = {
        original: true,
        optimised: true,
        thumb_400x400: true,
        thumb_200x200: true,
        thumb_800x800: true,
        landscape_800: true
      }
      Object.new.tap do |attacher|
        attacher.define_singleton_method(:derivatives) { derivatives }
        attacher.define_singleton_method(:remove_derivative) do |key, delete:|
          derivatives.delete(key)
        end
        attacher.define_singleton_method(:atomic_persist) { true }
      end
    end
    upload.define_singleton_method(:update_column) do |col, value|
      states << value if col == :aasm_state
      true
    end
    upload.define_singleton_method(:reload) { self }
    upload.define_singleton_method(:sync_optimised_derivative_from_disk!) { nil }
    upload.define_singleton_method(:optimised_master_ready?) { true }
    upload.define_singleton_method(:image_derivative?) do |key|
      image_attacher.derivatives.key?(key.to_sym)
    end
    thumbnail_pipeline = false
    upload.define_singleton_method(:create_thumbnails!) { thumbnail_pipeline = true }
    queued = 0
    upload.define_singleton_method(:enqueue_missing_derivative_jobs!) { queued += 1; 2 }

    assert upload.regenerate_crops_from_optimised!
    refute thumbnail_pipeline
    assert_equal 2, queued
    assert_equal %i[landscape_800], upload.image_attacher.derivatives.keys - %i[original optimised thumb_400x400 thumb_200x200 thumb_800x800]
  end

  test "swap_image! clears derived versions keeps original assigns file and resets state" do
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
    assert_equal %i[optimised landscape_800], removed
    assert upload.gallery_pipeline_restart_after_swap
  end

  test "regenerate_crops_from_optimised! is false without optimised master" do
    upload = Kubik::MediaUpload.new(aasm_state: "ready", image_data: { "id" => "x" })
    upload.define_singleton_method(:sync_optimised_derivative_from_disk!) { nil }
    upload.define_singleton_method(:optimised_master_ready?) { false }

    refute upload.regenerate_crops_from_optimised!
  end

  test "regenerate_crops_from_optimised! syncs optimised derivative from disk before crop regen" do
    upload = Kubik::MediaUpload.new(aasm_state: "ready", image_data: { "id" => "mediaupload/1/image/x.jpg" })
    derivatives = { original: true, landscape_800: true }
    synced = false
    upload.define_singleton_method(:image_attacher) do
      Object.new.tap do |attacher|
        attacher.define_singleton_method(:derivatives) { derivatives }
        attacher.define_singleton_method(:remove_derivative) { |key, delete:| derivatives.delete(key) }
        attacher.define_singleton_method(:atomic_persist) { true }
        attacher.define_singleton_method(:add_derivative) do |key, _io|
          derivatives[key] = true
          synced = true if key == :optimised
        end
      end
    end
    upload.define_singleton_method(:optimised_master_file_on_disk) { Pathname("/tmp/optimised-test.jpg") }
    upload.define_singleton_method(:update_column) { |*_args| true }
    upload.define_singleton_method(:reload) { self }
    upload.define_singleton_method(:may_create_thumbnails?) { true }
    queued = false
    upload.define_singleton_method(:create_thumbnails!) { queued = true }

    file_opener = proc do |_path, &block|
      block.call(StringIO.new("x")) if block
    end
    File.stub(:open, file_opener) do
      assert upload.regenerate_crops_from_optimised!
    end
    assert synced
    assert queued
    assert derivatives.key?(:optimised)
  end
end
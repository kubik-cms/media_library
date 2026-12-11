# frozen_string_literal: true
require "kubik_media_library/version"
require "kubik_media_library/configuration"
require "aasm"
require "activeadmin"
require "acts_as_list"
require "image_optim"
require "shrine"
require "kubik/uploadable"
require "kubik/media_picker_modal_url"
require "kubik/media_library"
require "kubik/derivatives_resolver"
require "kubik/derivatives_completion"
require "kubik/processing/format_support"
require "kubik/processing/adapter"
require "kubik/processing/vips_adapter"
require "kubik_media_library/view_helper"
require "kubik_media_library/public_url"
require "kubik_media_library/wysiwyg_pickable"
require "kubik_media_library/wysiwyg_plain_text"

# Optional dependencies
begin
  require "kubik_wysiwyg"
  KUBIK_WYSIWYG_AVAILABLE = true
rescue LoadError
  KUBIK_WYSIWYG_AVAILABLE = false
  # kubik_wysiwyg is not available, but that's okay
end

begin
  require "acts-as-taggable-on"
  ACTS_AS_TAGGABLE_ON_AVAILABLE = true
rescue LoadError
  ACTS_AS_TAGGABLE_ON_AVAILABLE = false
end

require "kubik_interface_elements"

module KubikMediaLibrary
  MODAL_GALLERY_TURBO_FRAME = "kubik_media_library_modal_frame"
  # Default turbo-frame id from @kubik-cms/interface_elements when triggers omit data-kubik-modal-frame-id.
  INTERFACE_ELEMENTS_DEFAULT_MODAL_FRAME = "kubik_modal_frame"

  MODAL_GALLERY_TURBO_FRAME_IDS = [
    MODAL_GALLERY_TURBO_FRAME,
    "media_library_frame",
    INTERFACE_ELEMENTS_DEFAULT_MODAL_FRAME
  ].freeze
  GALLERY_STREAM_NAME = "kubik_media_gallery"

  require "kubik_media_library/gallery_broadcaster"

  class << self
    def config
      @config ||= Configuration.new
    end

    def configure
      yield config
      @processor = config.processor if config.processor
    end

    def processor
      @processor ||= Kubik::Processing::VipsAdapter.new
    end

    def wysiwyg_available?
      KUBIK_WYSIWYG_AVAILABLE
    end

    def tagging_available?
      ACTS_AS_TAGGABLE_ON_AVAILABLE &&
        ActiveRecord::Base.connection.table_exists?("tags") &&
        ActiveRecord::Base.connection.table_exists?("taggings")
    rescue ActiveRecord::NoDatabaseError, ActiveRecord::ConnectionNotEstablished
      false
    end

    # Normalizes tag params from gallery filter forms (array, legacy media_tag, blanks).
    def normalize_gallery_media_tags(params)
      source = params.to_h.with_indifferent_access
      raw_tags = source[:media_tags]
      tags =
        if raw_tags.is_a?(String) && raw_tags.present?
          raw_tags.split(",").map(&:strip).reject(&:blank?)
        else
          Array(raw_tags).map { |tag| tag.to_s.strip }.reject(&:blank?)
        end
      if tags.empty? && source[:media_tag].present?
        tags = [source[:media_tag].to_s.strip]
      end
      tags.uniq
    end
  end

  module Rails
    class Engine < ::Rails::Engine
      isolate_namespace KubikMediaLibrary

      config.assets.precompile += %w( kubik_media_gallery.js )

      initializer "kubik_media_library.importmap_pin", after: :load_config_initializers do
        map = defined?(::Rails) && ::Rails.application.config.respond_to?(:kubik_importmap) &&
              ::Rails.application.config.kubik_importmap
        next unless map

        dist = root.join("package/dist/media_library.es.js")
        next unless dist.exist?

        map.pin "@kubik-cms/media_library",
                to: "kubik_media_library/media_library.es.js",
                preload: true
      end

      initializer :kubik_media_library_view_helper do
        ActiveSupport.on_load(:action_view) do
          include KubikMediaLibrary::ViewHelper
        end
      end

      initializer :kubik_media_library_wysiwyg_pickable do
        KubikMediaLibrary::WysiwygPickable.install!
      end

      initializer :kubik_media_library_active_admin do |app|
        lib_root = File.dirname(__FILE__)

        ActiveSupport.on_load(:active_admin) do
          ::ActiveAdmin.application.load_paths += Dir[File.join(lib_root, 'arbre')]
          ::ActiveAdmin.application.load_paths += Dir[File.join(lib_root, 'active_admin', 'views')]
        end

        app.config.to_prepare do
          require "kubik_media_library/gallery_broadcaster"
          load File.join(lib_root, "kubik_media_library", "gallery_filters.rb")

          require "kubik_media_library/active_admin/registration"

          Kubik.register_models!
          next unless KubikMediaLibrary.config.auto_register_active_admin

          begin
            ::ActiveAdmin.unregister Kubik::MediaUpload
          rescue NameError, NoMethodError
            # Resource not registered yet
          end

          KubikMediaLibrary::ActiveAdmin::Registration.register_media_upload!
        end
      end
    end
  end
end

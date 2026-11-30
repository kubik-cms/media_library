# frozen_string_literal: true

module KubikMediaLibrary
  module WysiwygPickable
    module_function

    def install!
      return unless KubikMediaLibrary.wysiwyg_available?
      return unless defined?(Kubik::MediaUpload)

      ActiveSupport.on_load(:kubik_media_upload) do
        base = Kubik::MediaUpload
        next if base.include?(Kubik::WysiwygPickable)

        base.prepend(KubikMediaLibrary::WysiwygReturnObject)
        base.include(Kubik::WysiwygPickable)

        base.singleton_class.class_eval do
          def wysiwyg_autocomplete_filter(relation, query)
            scoped = relation.gallery_files
            if query.blank?
              scoped.order(created_at: :desc)
            else
              gallery_search(scoped, query).order(created_at: :desc)
            end
          end
        end

        class_eval do
          def wysiwyg_display_name
            gallery_display_name
          end
        end
      end

    end

    module WysiwygReturnObject
      def return_object
        object = super
        return object unless file_data.present?

        object.except(:thumb).merge(thumb_icon: wysiwyg_gallery_file_icon)
      end

      def wysiwyg_thumb_url
        image_data.present? ? admin_image_thumbnail : nil
      end

      private

      def wysiwyg_gallery_file_icon
        format = file&.mime_type.to_s.split("/", 2).last.to_s
        format.include?("pdf") ? "picture_as_pdf" : "docs"
      end
    end
  end
end
# frozen_string_literal: true

module KubikMediaLibrary
  # Editor.js JSON in +additional_info+ (img_title, alt_text, etc.) for display/search helpers.
  module WysiwygPlainText
    module_function

    def editor_payload?(value)
      return false if value.blank?

      if value.is_a?(Hash)
        return true if value["blocks"].is_a?(Array) || value.key?("entityMap")
      end

      stripped = value.to_s.lstrip
      return false unless stripped.start_with?("{", "[")

      parsed = JSON.parse(stripped)
      parsed.is_a?(Hash) && (parsed["blocks"].is_a?(Array) || parsed.key?("entityMap"))
    rescue JSON::ParserError
      false
    end

    def empty_payload?(value)
      editor_payload?(value) && display_text(value).blank?
    end

    def display_text(value)
      return nil if value.blank?

      return value.to_s.strip.presence unless editor_payload?(value)

      extract_from_payload(value)
    end

    def strip_empty_wysiwyg_fields!(attrs)
      hash = attrs.to_h.with_indifferent_access
      %w[img_title alt_text img_credit document_title document_description].each do |key|
        next unless hash.key?(key)

        hash.delete(key) if empty_payload?(hash[key])
      end
      hash
    end

    def extract_from_payload(value)
      parsed =
        if value.is_a?(Hash)
          value
        else
          JSON.parse(value.to_s)
        end

      return nil unless parsed.is_a?(Hash) && parsed["blocks"].is_a?(Array)

      text = parsed["blocks"].map { |block| block_plain_text(block) }.join(" ").squish
      text.presence
    rescue JSON::ParserError
      nil
    end

    def block_plain_text(block)
      return "" unless block.is_a?(Hash)

      data = block["data"]
      return "" unless data.is_a?(Hash)

      if data["text"].present?
        return strip_tags(data["text"].to_s)
      end

      if data["items"].is_a?(Array)
        return data["items"].map { |item| strip_tags(item.to_s) }.join(" ").squish
      end

      if data["content"].present?
        return strip_tags(data["content"].to_s)
      end

      ""
    end

    def strip_tags(html)
      ActionController::Base.helpers.strip_tags(html.to_s).squish
    end
  end
end
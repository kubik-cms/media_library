class CreateImageThumbnailsJob < ApplicationJob
  after_perform do |job|
    record = job.arguments.first
    record.reload
    if record.may_resize?
      record.resize!
    elsif record.aasm_state == "resizing"
      record.enqueue_missing_derivative_jobs!
    end
    Kubik::DerivativesCompletion.finalize_if_complete!(record)
  end

  def perform(record)
    record.with_lock do
      record.reload
      return unless record.image_data.present?
      return unless record.aasm_state == "thumbnails"

      attacher = record.image_attacher
      Kubik::MediaUpload::REQUIRED_THUMB_DERIVATIVES.each do |thumb_name, options|
        if record.image_derivative?(thumb_name)
          KubikMediaLibrary.processor.backfill_modern_variants(record, attacher, thumb_name)
          next
        end

        next unless record.aasm_state == "thumbnails"

        resolved_options = Kubik::MediaUpload.available_derivatives.dig(:thumb, thumb_name) || options
        KubikMediaLibrary.processor.create_derivative(record, attacher, thumb_name, resolved_options)
      end
      record.save
    end
  end
end

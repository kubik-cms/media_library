# frozen_string_literal: true

require "test_helper"
require "active_job/test_helper"
require "kubik/pdf_preview_generator"

class ProcessPdfPreviewJobTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  setup do
    @pdf_path = file_fixture("test_document.pdf")
  end

  test "enqueues when a PDF media upload is created" do
    upload = Kubik::MediaUpload.create!(file: File.open(@pdf_path, "rb"))

    assert_enqueued_with(job: ProcessPdfPreviewJob) do
      upload.enqueue_pdf_preview_if_missing!
    end
  end

  test "generates preview derivatives and marks upload ready" do
    upload = Kubik::MediaUpload.create!(file: File.open(@pdf_path, "rb"))
    Kubik::PdfPreviewGenerator.stub(:call, lambda { |attacher|
      attacher.add_derivative(:optimised, KubikMediaLibrary::TestFileFixtures.open_test_cover_jpeg)
      attacher.add_derivative(:thumb_400x400, KubikMediaLibrary::TestFileFixtures.open_test_cover_jpeg)
      attacher.atomic_persist
    }) do
      ProcessPdfPreviewJob.perform_now(upload)
    end

    upload.reload
    assert upload.ready?, "expected aasm_state ready, got #{upload.aasm_state}"
    assert upload.file_preview_derivative?(:thumb_400x400)
    assert upload.file_preview_derivative?(:optimised)
    assert upload.file_preview_available?
    assert_includes upload.admin_file_thumbnail, "/uploads/"
  end
end

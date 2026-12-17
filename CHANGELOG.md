## [Unreleased]

## [0.2.22] - 2026-12-17

### Package

- `@kubik-cms/media_library` **0.1.16** (npm metadata; matches `package/` on this release).

## [0.2.21] - 2026-12-17

### Fixed

- Gallery **multiple image selector**: cache compiled Lodash templates per controller (stops `lodash.templateSources` growth / memory leak on each thumbnail render).
- `patchMultipleImageSelectorController` no longer reassigns `relatedMediaValue` on every paint (only when normalization changes data), avoiding runaway re-renders when picking gallery images.
- Gallery swap payload uses `${returnPayload}` and `galleryImageTemplateData` so Lodash templates do not reference an undefined `id` on new rows; position fields use `imageData.position` so the add tile renders after the first image.

### Package

- Bump `@kubik-cms/media_library` to **0.1.15** (`npm run build` in `package/`, then `bin/kubik-gems sync --link-js` in host apps).

## [0.2.20] - 2026-12-11

### Fixed

- **Media picker modal** live gallery updates (upload and processing) use a dedicated Turbo stream and selectable tiles instead of the full library item partial (wrong size, link to edit).
- **Regenerate crops** keeps thumbnail derivatives, uses a fast path to queue missing `ResizeImagesJob`s when uploads are already in `resizing`, and `CreateImageThumbnailsJob` re-queues resize work when the record is stuck in `resizing`.
- Thumbnail **WebP/AVIF** variants are preserved on crop regen, backfilled when the raster thumb exists without modern formats, and queued from the crop fast path when needed.
- `swap_image!` no longer calls instance `after_commit` (raises in Active Record); reprocessing still starts via `after_commit :start_gallery_image_processing!` when the swapped file is in store.
- **Gallery display name** no longer shows raw Editor.js JSON when `img_title` is an empty WYSIWYG payload (falls back to filename); swap/update no longer overwrites titles with empty editor state from untouched fields.
- **Swap image** automatically restarts the optimise → thumbnails → crops pipeline after Shrine promotes the replacement file to store (without using invalid instance `after_commit`).
- Redirect after swap no longer queues resize jobs while the upload is still in the initial `uploaded` state.

### Changed

- Edit-screen **Swap image** is a single file field under the preview (label “Swap image”, hint text); the collapsible wrapper is removed.
- Image edit form shows a single swap file field under the preview (fix ActiveAdmin Arbre duplication when the field was rendered via an ERB partial inside `text_node`).

## [0.2.19] - 2026-12-11

### Fixed

- Available versions tab no longer shows the optimised URL as a stand-in for missing crops (labels missing derivatives as “not generated yet”).
- `ResizeImagesJob` / `CreateImageThumbnailsJob` use row locks and skip existing derivatives to avoid concurrent `image_data` races dropping crops.
- After successful re-optimise / crop regen, any still-missing base versions are re-queued automatically.

## [0.2.18] - 2026-12-11

### Fixed

- ActiveAdmin `member_action :regenerate` / `:regenerate_crops` without blocks was replacing the controller implementations and returning **204 No Content** (no pipeline, no redirect). Logic now lives in the `member_action` blocks.

## [0.2.17] - 2026-12-11

### Fixed

- `regenerate_derivatives!` reloads AASM state after resetting to `uploaded` so `process!` runs from `ready` (and other) states and jobs are enqueued.
- Re-optimise admin action shows an alert when regeneration fails instead of always showing success.

## [0.2.16] - 2026-12-11

### Added

- Edit-screen **swap image** via expandable field under the preview (submits with **Update**); `swap_image!`, `regenerate_crops_from_optimised!`, and optimised-on-disk detection on `Kubik::MediaUpload`.
- ActiveAdmin edit title-bar member actions **Re-optimise** and **Regenerate crops** (POST, `data-turbo=false`).

### Changed

- Gallery index tiles keep copy link and delete only; pipeline controls are not shown on the index.
- Edit **Update** redirects back to the same media edit screen with flash (was gallery index).
- Regenerate crops syncs a missing Shrine `:optimised` derivative from an `optimised-*` file on disk when present.

### Removed

- Legend-header icon shortcuts and separate `swap_image` member action (swap uses **Update**).

No npm package release for this version (`@kubik-cms/media_library` unchanged).

### Fixed

- `swap_image!` no longer removes the Shrine `:original` derivative before assigning the replacement file (which could leave the attacher without a stable attachment).
- After swap, the optimise → thumbnail → resize pipeline is restarted once the new file is promoted to store (`gallery_image_in_store?`); gallery processing no longer starts while the attachment is still in cache.

## [0.2.15] - 2026-12-06

### Added

- `spec.required_ruby_version` set to **>= 3.0** (Ruby 3.x and 4.x supported).
- CI matrix on Ruby **3.2**, **3.3**, **3.4**, and **4.0** with PostgreSQL; `bundler-audit` job on every push/PR.
- `rake bundle:audit:check` / `rake bundle:audit:update` (via `bundler-audit` dev dependency).
- Ruby **4.0** Gemfile entries for default gems removed from stdlib (`benchmark`, `ostruct`).

### Changed

- **`image_processing` >= 2.0.3** and explicit **`mini_magick` >= 5.0** (security advisories; required by image_processing 2.x).
- **`ruby-vips` >= 2.2.1**.
- Dependency refresh (`addressable`, `rexml`, `rubyzip`, `selenium-webdriver`, etc.) — lockfile passes `bundler-audit`.

### Fixed

- `KubikMediaLibrary.normalize_gallery_media_tags` correctly splits comma-separated `media_tags` strings from filter forms.

### Upgrading host apps (Rails 8+)

- Pin **`formtastic` >= 6.0** in the Gemfile. ActiveAdmin may still resolve Formtastic 4.x, which calls removed `ActiveSupport::Deprecation.silence` and breaks admin forms.
- After `bundle update kubik_media_library`, run `bundle update image_processing mini_magick` if versions are constrained elsewhere.

No npm package release for this version (`@kubik-cms/media_library` unchanged).

## [0.2.14] - 2026-11-30

### Added

- Gallery drag-reorder (`applyMultipleImageDragReorder`) and nested join-row ID helpers (`patchMultipleImageSelectorController`, `normalizeGalleryUploadEntry`, `joinUploadIdFrom`).
- Optional WYSIWYG pickable wiring for `Kubik::MediaUpload` (admin search + engine initializer).

### Package

- Bump `@kubik-cms/media_library` to **0.1.14** (`npm run build` in `package/`, then `bin/kubik-gems sync --link-js` in host apps).

## [0.2.13] - 2026-11-04

### Added

- `Kubik::MediaPickerModalUrl` for shared image/file picker modal URLs (optional `media_type` query param).

### Changed

- `KubikMediaLibrary::PublicUrl` resolves more host-app asset and Shrine URL shapes; expanded tests.
- Single/multiple media Formtastic inputs use the shared picker URL helper.

### Package

- `@kubik-cms/media_library` **0.1.12** — rebuild `package/` after pull.

## [0.2.12] - 2026-10-10

### Fixed

- Media gallery status partial no longer raises when `kubik_ai` is present but predates `KubikAi::Media::GalleryIndicator` (checks `defined?(KubikAi::Media::GalleryIndicator)` instead of `defined?(KubikAi)`).

## [0.2.11] - 2026-10-09

### Fixed

- Media picker image templates use `tag.img` for thumbnail placeholders so Rails 8 does not render attribute hashes as element text. Lodash still interpolates `src="${thumb}"` (root-relative URLs from `admin_image_thumbnail`).

## [0.2.9] - 2026-09-28

### Changed

- `kubik_interface_elements` is a required dependency (filter/tag UI); removed duplicate fallback helpers.
- Media picker passes `data-kubik-modal-frame-id` for the shared modal shell.
- Modal gallery index accepts the interface-elements default frame id (`kubik_modal_frame`) and echoes the request frame id in `_modal_gallery_frame`.

## [0.2.7] - 2026-08-25

### Added

- `Kubik::MediaUpload` helpers: `image_derivative?`, `modern_derivative_key`, `modern_derivative_available?`, `preferred_image_derivative`
- `KubikMediaLibrary::ViewHelper` with `kubik_image_url`, `kubik_srcset`, and `kubik_picture_tag`
- Helpers use `KubikMediaLibrary.processor.available_modern_formats` (AVIF preferred over WebP in `<picture>`)
- README section documenting the `<picture>` serving pattern

### Fixed

- `Attacher.default_url` uses expression values instead of `return`/`next` inside the block

## [0.2.6] - 2026-08-25

### Fixed

- `FormatSupport` now recognises dotted Vips suffixes (`.webp`, `.avif`) and runs an encoding smoke test before enabling a format
- `VipsAdapter` generates WebP/AVIF variants before persisting the base derivative (temp file was deleted too early)
- Runtime encode failures call `FormatSupport.mark_unavailable!` so `derivatives_complete?` does not wait for formats that cannot be created

### Added

- Admin "Available versions" tab lists WebP/AVIF variants alongside base derivatives
- Tests for suffix detection and WebP derivative generation
- README and generator docs for runtime dependencies (`libvips`, `libwebp`, `libavif`, `libheif`)
- `libwebp-dev` added to gem Dockerfile

## [0.2.5] - 2026-08-25

### Fixed

- Use Shrine `remove_derivative(key, delete: true)` instead of non-existent `delete_derivative` in `regenerate_derivatives!`

## [0.2.4] - 2026-08-25

### Fixed

- Remove `ActiveSupport.on_load(:active_record)` from `lib/kubik/media_library.rb` so models load only in engine `to_prepare` (after uploaders are available)
- Remove `rescue NameError` from Shrine uploader includes on `Kubik::MediaUpload` so missing uploaders fail loudly at boot

### Added

- Boot test asserting `Kubik::MediaUpload` has Shrine image/file attachments after application load

## [0.2.3] - 2026-08-25

### Fixed

- Remove `config.batch_actions = false` from ActiveAdmin registration (not supported on all ActiveAdmin versions; custom gallery index does not use batch actions anyway)
- Defer ActiveAdmin load path setup to `ActiveSupport.on_load(:active_admin)` so extensions are available before registration

## [0.2.2] - 2026-08-25

### Fixed

- Use `::ActiveAdmin` in engine initializer (avoids lookup under `KubikMediaLibrary::ActiveAdmin` with `isolate_namespace`)
- Defer loading `Kubik::Upload` and `Kubik::MediaUpload` until `to_prepare` / registration (not during `Bundler.require`)
- Inherit models from `ActiveRecord::Base` instead of `ApplicationRecord` (host `ApplicationRecord` is not available at gem load time)

## [0.2.1] - 2026-08-25

### Fixed

- Correct `require_relative` path in ActiveAdmin registration (`../../kubik/media_library`)
- Use `::ApplicationRecord` for `Kubik::MediaUpload` and `Kubik::Upload` so host apps do not need `Kubik::ApplicationRecord`

## [0.2.0] - 2026-08-25

### Added

- `KubikMediaLibrary.configure` for derivative customization, modern formats, and ActiveAdmin settings
- Social/meta-tag derivative group (`social_og`, `social_twitter_large`, `social_linkedin`, etc.)
- Pluggable processing adapter (`Kubik::Processing::VipsAdapter` by default)
- WebP and AVIF parallel derivatives with graceful fallback when encoding libraries are unavailable
- `regenerate_derivatives!` on `Kubik::MediaUpload` plus ActiveAdmin regenerate actions (index + edit)
- Configurable ActiveAdmin menu via `active_admin_menu`, `active_admin_customize`, and optional full host registration
- Install generator now adds `config/initializers/kubik_media_library.rb`
- Robust derivative completion check using expected derivative name sets

### Changed

- ActiveAdmin resource registration moved to `KubikMediaLibrary::ActiveAdmin::Registration` (loaded via `to_prepare`)
- Image processing jobs delegate to `KubikMediaLibrary.processor`
- Thumbnail generation reads from derivative config (required thumbs always preserved)
- Missing derivative URLs fall back to `:optimised`, then original; modern format URLs fall back to base derivative first
- Bumped minimum dependency versions in gemspec

### Removed

- Passive `lib/active_admin/media_uploads.rb` load-path registration (replaced by registration module)

## [0.1.36]

- Added optional dependency support for `kubik_wysiwyg`
- Added `KubikMediaLibrary.wysiwyg_available?` method to check if WYSIWYG functionality is available
- Updated media upload forms to conditionally use WYSIWYG editors when available

## [0.1.4] - 2021-06-04

- Changes to syntax for instantiation methods in model

## [0.1.0] - 2021-06-04

- Initial release

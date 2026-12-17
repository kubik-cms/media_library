function mediaUploadIdFrom(entry) {
  if (!entry || typeof entry !== 'object') return null
  const raw = entry.kubik_media_upload_id ?? entry.kubik_media_uploadId ?? entry.media_upload_id
  if (raw != null && raw !== '') return parseInt(raw, 10)
  const id = entry.id
  if (id == null || id === '') return null
  return parseInt(id, 10)
}

export function joinUploadIdFrom(entry) {
  if (!entry || typeof entry !== 'object') return null
  const joinId = entry.upload_id ?? entry.uploadId
  if (joinId != null && joinId !== '') return parseInt(joinId, 10)

  const mediaId = mediaUploadIdFrom(entry)
  const id = entry.id
  if (id == null || id === '' || mediaId == null) return null

  const parsedId = parseInt(id, 10)
  if (Number.isNaN(parsedId) || Number.isNaN(mediaId)) return null

  if (parsedId !== mediaId) return parsedId

  return null
}

export function galleryImageTemplateData(image, index) {
  const position = image.position ?? index + 1
  const base = { ...image, index, position }
  const joinId = joinUploadIdFrom(base)
  const returnPayload = { index }
  if (joinId != null) {
    returnPayload.id = joinId
  }
  return {
    ...base,
    id: joinId != null ? joinId : '',
    returnPayload: JSON.stringify(returnPayload),
  }
}

export function normalizeGalleryUploadEntry(entry) {
  if (!entry || typeof entry !== 'object') return entry

  const mediaId = mediaUploadIdFrom(entry)
  const joinId = joinUploadIdFrom(entry)
  const next = { ...entry }

  if (mediaId != null && !Number.isNaN(mediaId)) {
    next.kubik_media_upload_id = mediaId
  }

  if (joinId != null && !Number.isNaN(joinId)) {
    next.id = joinId
  } else {
    delete next.id
  }

  return next
}

function positionFieldName(wrapper, index) {
  const scoped = wrapper.querySelector(
    `input[name*="gallery_uploads_attributes"][name*="[${index}]"][name*="kubik_media_upload_id"]`,
  )
  if (scoped?.name) {
    return scoped.name.replace(/\[kubik_media_upload_id\]$/, '[position]')
  }

  const any = wrapper.querySelector('input[name*="gallery_uploads_attributes"]')
  if (any?.name) {
    const prefix = any.name.replace(/\[\d+\]\[[^\]]+\]$/, '')
    return `${prefix}[${index}][position]`
  }

  const nested = wrapper.querySelector('input[name*="uploads_attributes"]')
  if (nested?.name) {
    const prefix = nested.name.replace(/\[\d+\]\[[^\]]+\]$/, '')
    return `${prefix}[${index}][position]`
  }

  return null
}

function appendPositionField(container, wrapper, index, position) {
  const name = positionFieldName(wrapper, index)
  if (!name) return

  const input = document.createElement('input')
  input.type = 'hidden'
  input.name = name
  input.value = String(position)
  input.className = 'kubik-gallery-upload-position'
  container.appendChild(input)
}

export function patchMultipleImageSelectorController(ControllerClass) {
  if (!ControllerClass || ControllerClass.__kubikNestedIdPatch) return

  ControllerClass.prototype._renderImages = function renderGalleryNestedFields() {
    const entries = (this.relatedMediaValue || []).map((entry) => normalizeGalleryUploadEntry(entry))
    if (JSON.stringify(entries) !== JSON.stringify(this.relatedMediaValue || [])) {
      this.relatedMediaValue = entries
      return
    }

    this.imageContainerTarget.innerHTML = ''
    entries.forEach(function renderEntry(image, index) {
      const imageData = galleryImageTemplateData(image, index)
      const hasThumb = image.thumb && image.thumb.length > 0

      if (hasThumb) {
        if (imageData.deleteImage) {
          this.imageContainerTarget.innerHTML += this.existingFieldsDeleteTemplate(imageData)
        } else {
          this.imageContainerTarget.innerHTML += this.imageTemplate(imageData)
        }
      }

      if (joinUploadIdFrom(imageData) != null) {
        this.imageContainerTarget.innerHTML += this.existingFieldsTemplate(imageData)
      } else if (imageData.kubik_media_upload_id != null) {
        this.imageContainerTarget.innerHTML += this.newFieldsTemplate(imageData)
      }

      appendPositionField(this.imageContainerTarget, this.element, index, imageData.position)
    }, this)
    this.imageContainerTarget.innerHTML += this.emptyTemplate()

    this.imageContainerTarget.querySelectorAll('img[data-thumb-src]').forEach((img) => {
      const src = img.dataset.thumbSrc
      if (!src) return
      img.src = src
      img.removeAttribute('data-thumb-src')
    })
  }

  ControllerClass.prototype.receiveModalReturn = function receiveModalReturnNormalized(returnObject) {
    const payload = normalizeGalleryUploadEntry(returnObject.payload)
    const slotIndex =
      returnObject.return_payload && typeof returnObject.return_payload.index !== 'undefined'
        ? parseInt(returnObject.return_payload.index, 10)
        : null

    if (slotIndex != null && !Number.isNaN(slotIndex)) {
      const existing = this.relatedMediaValue[slotIndex]
      const joinId = joinUploadIdFrom(existing)
      const merged = { ...payload, ...returnObject.return_payload }
      if (joinId != null) {
        merged.id = joinId
        merged.kubik_media_upload_id = payload.kubik_media_upload_id ?? mediaUploadIdFrom(payload)
      } else {
        delete merged.id
      }
      const next = [
        ...this.relatedMediaValue.slice(0, slotIndex),
        merged,
        ...this.relatedMediaValue.slice(slotIndex + 1),
      ]
      next.forEach((entry, index) => {
        entry.position = index + 1
      })
      this.relatedMediaValue = next
      return
    }

    const position = this.relatedMediaValue.length + 1
    this.relatedMediaValue = [...this.relatedMediaValue, { ...payload, position }]
  }

  ControllerClass.__kubikNestedIdPatch = true
}
import { Controller } from "@hotwired/stimulus"
import { TemplateExecutor } from 'lodash'
import { applyTemplateImageSources } from '../apply_template_image_sources'
import { LodashTemplateCache } from '../lodash_template_cache'
import { galleryImageTemplateData, joinUploadIdFrom } from '../multiple_image_selector_nested_ids'

export default class extends Controller {
  private readonly templateCache = new LodashTemplateCache()
  relatedMediaValue: Array<{id: number; thumb: string; deleteImage: boolean}>
  imageContainerTarget: HTMLElement
  imageTemplateTarget: HTMLElement
  emptyTemplateTarget: HTMLElement
  existingFieldsDeleteTemplateTarget: HTMLElement
  newFieldsTemplateTarget: HTMLElement
  existingFieldsTemplateTarget: HTMLElement
  static values = {
    relatedMedia: { type: Array, default: [] }
  }

  static targets = [
    'imageContainer',
    'emptyTemplate',
    'imageTemplate',
    'newFieldsDeleteTemplate',
    'newFieldsTemplate',
    'existingFieldsTemplate',
    'existingFieldsDeleteTemplate',
    'associationId',
    'mediaUploadId',
    'mediaUploadDelete'
  ]


  connect(): void {
    this._renderImages()
  }

  _renderImages(): void {
    this.imageContainerTarget.innerHTML = ''
    this.relatedMediaValue.forEach( function(image, index) {
      const imageData = galleryImageTemplateData(image, index)
      if(image.thumb && image.thumb.length > 0) {
        if(imageData.deleteImage) {
          this.imageContainerTarget.innerHTML += this.existingFieldsDeleteTemplate(imageData)
        } else {
          this.imageContainerTarget.innerHTML += this.imageTemplate(imageData)
        }
        if(joinUploadIdFrom(imageData) != null) {
          this.imageContainerTarget.innerHTML += this.existingFieldsTemplate(imageData)
        } else {
          this.imageContainerTarget.innerHTML += this.newFieldsTemplate(imageData)
        }
      }
    }, this)
    this.imageContainerTarget.innerHTML += this.emptyTemplate()
    applyTemplateImageSources(this.imageContainerTarget)
  }

  get imageTemplate(): TemplateExecutor {
    return this.templateCache.compile('image', this.imageTemplateTarget.innerHTML)
  }

  get emptyTemplate(): TemplateExecutor {
    return this.templateCache.compile('empty', this.emptyTemplateTarget.innerHTML)
  }

  get existingFieldsDeleteTemplate(): TemplateExecutor {
    return this.templateCache.compile('existingDelete', this.existingFieldsDeleteTemplateTarget.innerHTML)
  }

  get existingFieldsTemplate(): TemplateExecutor {
    return this.templateCache.compile('existingFields', this.existingFieldsTemplateTarget.innerHTML)
  }

  get newFieldsTemplate(): TemplateExecutor {
    return this.templateCache.compile('newFields', this.newFieldsTemplateTarget.innerHTML)
  }
  relatedMediaValueChanged(): void {
    this._renderImages()
  }
  receiveModalReturn(returnObject): void {
    if(typeof returnObject.return_payload.index !== 'undefined') {
      this.relatedMediaValue = [
        ...this.relatedMediaValue.slice(0, returnObject.return_payload.index),
        Object.assign(returnObject.payload, returnObject.return_payload),
        ...this.relatedMediaValue.slice(returnObject.return_payload.index + 1)
      ]
    } else {
      this.relatedMediaValue = [
        ...this.relatedMediaValue,
        Object.assign(returnObject.payload, {})
      ]
    }
  }
  removeImage(e: Event): void {

    if(!(e.currentTarget instanceof HTMLElement)) {
      return
    }
    var index = parseInt(e.currentTarget.dataset.imageIndex)
    if(this.relatedMediaValue.length > 0 && this.relatedMediaValue[index].id) {
      this.relatedMediaValue = Object.assign([], this.relatedMediaValue, {[index]: Object.assign(this.relatedMediaValue[index], { deleteImage: true })})
    } else {
      this.relatedMediaValue = [
        ...this.relatedMediaValue.slice(0, (index)),
        ...this.relatedMediaValue.slice(index + 1)
      ]
    }
  }
}

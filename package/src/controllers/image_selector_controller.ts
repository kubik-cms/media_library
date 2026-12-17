import { Controller } from "@hotwired/stimulus"
import { TemplateExecutor } from 'lodash'
import { applyTemplateImageSources } from '../apply_template_image_sources'
import { LodashTemplateCache } from '../lodash_template_cache'

export default class extends Controller {
  private readonly templateCache = new LodashTemplateCache()
  idValue: Number
  relatedMediaValue: {
    id: Number;
    kubik_media_upload_id: Number;
    thumb: Array<Object>;
  }
  newFieldsTemplateTarget: HTMLElement
  existingFieldsTemplateTarget: HTMLElement
  existingFieldsDeleteTemplateTarget: HTMLElement
  emptyTemplateTarget: HTMLElement
  imageContainerTarget: HTMLElement
  imageTemplateTarget: HTMLElement


  static values = {
    id: Number,
    relatedMedia: Object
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
    this._renderResults()
  }

  _renderResults(): void {
    if(this.relatedMediaValue.thumb && this.relatedMediaValue.thumb.length > 0) {
      this.imageContainerTarget.innerHTML = this.imageTemplate(this.relatedMediaValue)
      if(this.idValue) {
        this.imageContainerTarget.innerHTML += this.existingFieldsTemplate(this.relatedMediaValue)
      } else {
        this.imageContainerTarget.innerHTML += this.newFieldsTemplate(this.relatedMediaValue)
      }
    } else {
      this.imageContainerTarget.innerHTML = this.emptyTemplate(this.relatedMediaValue)
      if(this.idValue) {
        this.imageContainerTarget.innerHTML += this.existingFieldsDeleteTemplate(this.relatedMediaValue)
      }
    }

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
    this._renderResults()
  }

  receiveModalReturn(returnObject): void {
    this.relatedMediaValue = returnObject.payload
  }

  removeImage(): void {
    this.relatedMediaValue = { id: this.idValue, thumb: null, kubik_media_upload_id: null }
  }
}

const DROP_PLACEHOLDER_CLASS = 'kubik-media-gallery--drop-placeholder'
const DRAG_HANDLE_CLASS = 'kubik-media-gallery--drag-handle'

function stimulusApp() {
  return window.KubikInterfaceStimulus
}

function imageSlots(container) {
  return [...container.querySelectorAll(':scope > .kubik-image-placeholder')]
}

function slotForHandle(target, container) {
  const handle = target.closest(`.${DRAG_HANDLE_CLASS}`)
  if (!handle || !container.contains(handle)) return null
  const slot = handle.closest('.kubik-image-placeholder')
  if (!slot || slot === container || !container.contains(slot)) return null
  return slot
}

function insertBeforeSlot(event, slot) {
  const rect = slot.getBoundingClientRect()
  const midY = rect.top + rect.height / 2
  if (Math.abs(event.clientY - midY) > rect.height * 0.35) {
    return event.clientY < midY
  }
  return event.clientX < rect.left + rect.width / 2
}

function persistOrder(container, controller) {
  const slots = imageSlots(container)
  const media = [...(controller.relatedMediaValue || [])]
  if (media.length < 2 || slots.length < 2) return

  const indices = slots.map((slot) => {
    const raw = slot.querySelector('[data-image-index]')?.getAttribute('data-image-index')
    return raw == null ? null : parseInt(raw, 10)
  })
  if (indices.some((value) => value == null || Number.isNaN(value))) return

  const reordered = indices.map((index) => media[index]).filter(Boolean)
  if (reordered.length !== media.length) return

  reordered.forEach((entry, index) => {
    entry.position = index + 1
  })
  controller.relatedMediaValue = reordered
}

function decorateReorderable(container) {
  const slots = imageSlots(container)
  if (slots.length < 2) {
    container.classList.remove('kubik-media-gallery--reorderable')
    return
  }

  container.classList.add('kubik-media-gallery--reorderable')
  slots.forEach((slot) => {
    const image = slot.querySelector('.kubik-media-gallery--media_item_container--image')
    if (!image) return
    image.classList.add(DRAG_HANDLE_CLASS)
    image.setAttribute('title', 'Drag to reorder')
    image.setAttribute('draggable', 'false')
  })
}

function watchImageContainer(container) {
  if (container.dataset.kubikGalleryReorderWatch === 'true') return
  container.dataset.kubikGalleryReorderWatch = 'true'
  const observer = new MutationObserver(() => decorateReorderable(container))
  observer.observe(container, { childList: true })
  decorateReorderable(container)
}

function createDropPlaceholder(slot) {
  const placeholder = document.createElement('div')
  placeholder.className = DROP_PLACEHOLDER_CLASS
  placeholder.setAttribute('aria-hidden', 'true')
  placeholder.style.width = `${slot.offsetWidth}px`
  placeholder.style.height = `${slot.offsetHeight}px`
  return placeholder
}

function movePlaceholder(container, over, placeholder, insertBefore) {
  let reference = insertBefore ? over : over.nextElementSibling
  while (reference && reference === placeholder) {
    reference = reference.nextElementSibling
  }
  if (!reference) {
    const addTile = container.querySelector(':scope > .kubik-media-gallery--file_select_container')
    container.insertBefore(placeholder, addTile)
    return
  }
  container.insertBefore(placeholder, reference)
}

function installSortable(wrapper, controller) {
  if (wrapper.dataset.kubikGallerySortable === 'true') return
  wrapper.dataset.kubikGallerySortable = 'true'

  const container = () => controller.imageContainerTarget
  if (!container()) return

  watchImageContainer(container())

  let dragging = null

  const finishDrag = (event) => {
    if (!dragging) return
    if (event.type === 'pointerup' && event.pointerId !== dragging.pointerId) return

    document.removeEventListener('pointermove', onPointerMove, true)
    document.removeEventListener('pointerup', finishDrag, true)
    document.removeEventListener('pointercancel', finishDrag, true)

    const { slot, ghost, placeholder } = dragging
    const root = container()
    ghost?.remove()
    root?.classList.remove('kubik-media-gallery--drag-active')

    if (root && placeholder.parentElement === root) {
      root.insertBefore(slot, placeholder)
      placeholder.remove()
      persistOrder(root, controller)
    } else if (root && slot.parentElement !== root) {
      root.appendChild(slot)
    }

    dragging = null
  }

  const onPointerMove = (event) => {
    if (!dragging || event.pointerId !== dragging.pointerId) return

    const root = container()
    const { ghost, placeholder } = dragging
    if (ghost) {
      ghost.style.left = `${event.clientX - dragging.offsetX}px`
      ghost.style.top = `${event.clientY - dragging.offsetY}px`
    }

    const target = document.elementFromPoint(event.clientX, event.clientY)
    let over = target?.closest('.kubik-image-placeholder')
    if (!over || over === root || !root?.contains(over)) {
      if (target?.closest(`.${DROP_PLACEHOLDER_CLASS}`)) return
      return
    }

    movePlaceholder(root, over, placeholder, insertBeforeSlot(event, over))
  }

  wrapper.addEventListener(
    'pointerdown',
    (event) => {
      const root = container()
      if (!root) return

      const slot = slotForHandle(event.target, root)
      if (!slot || imageSlots(root).length < 2) return
      if (event.target.closest('[data-action*="removeImage"]')) return
      if (event.target.closest('[data-kubik-modal-action]')) return

      event.preventDefault()
      event.stopPropagation()

      const rect = slot.getBoundingClientRect()
      const placeholder = createDropPlaceholder(slot)
      root.insertBefore(placeholder, slot)
      root.removeChild(slot)
      root.classList.add('kubik-media-gallery--drag-active')

      const ghost = slot.cloneNode(true)
      ghost.classList.add('kubik-media-gallery--drag-ghost')
      ghost.setAttribute('aria-hidden', 'true')
      ghost.style.position = 'fixed'
      ghost.style.width = `${rect.width}px`
      ghost.style.height = `${rect.height}px`
      ghost.style.left = `${event.clientX - rect.width / 2}px`
      ghost.style.top = `${event.clientY - rect.height / 2}px`
      ghost.style.zIndex = '100000'
      ghost.style.pointerEvents = 'none'
      document.body.appendChild(ghost)

      dragging = {
        slot,
        ghost,
        placeholder,
        pointerId: event.pointerId,
        offsetX: event.clientX - rect.left,
        offsetY: event.clientY - rect.top,
      }

      document.addEventListener('pointermove', onPointerMove, true)
      document.addEventListener('pointerup', finishDrag, true)
      document.addEventListener('pointercancel', finishDrag, true)
    },
    true,
  )
}

function scanMultipleImageSelectors(scope = document) {
  const app = stimulusApp()
  if (!app) return

  scope.querySelectorAll('[data-controller~="multiple_image_selector"]').forEach((wrapper) => {
    const controller = app.getControllerForElementAndIdentifier(wrapper, 'multiple_image_selector')
    if (!controller?.imageContainerTarget) return
    installSortable(wrapper, controller)
  })
}

export default function applyMultipleImageDragReorder() {
  scanMultipleImageSelectors()
  document.addEventListener('turbo:load', () => scanMultipleImageSelectors())
  document.addEventListener('turbo:frame-load', (event) => {
    if (event.target instanceof Element) scanMultipleImageSelectors(event.target)
  })
}

export { scanMultipleImageSelectors }
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["overlay", "panel"]

  open() {
    this.overlayTarget.classList.remove("hidden")
    document.body.classList.add("overflow-hidden")
    this.panelTarget.focus()
  }

  close() {
    this.overlayTarget.classList.add("hidden")
    document.body.classList.remove("overflow-hidden")
  }

  closeOnBackdrop(event) {
    if (event.target === this.overlayTarget) this.close()
  }

  closeOnEsc(event) {
    if (event.key === "Escape") this.close()
  }

  closeOnSuccess(event) {
    if (event.detail.success) this.close()
  }
}

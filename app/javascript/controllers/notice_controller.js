import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { event: Number, emptied: String }

  close() {
    this.element.remove()
  }

  // A refresh keeps what is written in every form. Only the one that was just saved starts again.
  eventValueChanged() {
    const form = document.getElementById(this.emptiedValue)
    form?.reset()
    form?.querySelector("[data-controller~=focus]")?.focus()
  }
}

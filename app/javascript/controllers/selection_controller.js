import { Controller } from "@hotwired/stimulus"

// The boxes of the rows belong to this form from afar, so it counts them on every change of the page.
export default class extends Controller {
  static targets = ["count", "action"]
  static values = { none: String, one: String, other: String }

  connect() {
    this.count()
  }

  count() {
    const chosen = document.querySelectorAll(`input[form="${this.element.id}"]:checked`).length
    this.countTarget.textContent = chosen === 0 ? this.noneValue : chosen === 1 ? this.oneValue : this.otherValue.replace("%{count}", chosen)
    this.actionTargets.forEach(button => { button.disabled = chosen === 0 })
  }
}

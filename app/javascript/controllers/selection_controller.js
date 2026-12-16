import { Controller } from "@hotwired/stimulus"

// The boxes of the rows belong to this form from afar, so it counts them on every change of the page.
export default class extends Controller {
  static targets = ["count", "action", "label"]
  static values = { none: String, one: String, other: String }

  connect() {
    this.count()
  }

  count() {
    const boxes = [...document.querySelectorAll(`input[form="${this.element.id}"]:checked`)]
    const chosen = boxes.length
    this.element.dataset.changesStory = boxes.map(box => box.value).join(",")
    this.countTarget.textContent = chosen === 0 ? this.noneValue : chosen === 1 ? this.oneValue : this.otherValue.replace("%{count}", chosen)
    this.actionTargets.forEach(button => { button.disabled = chosen === 0 })
    this.element.toggleAttribute("data-empty", chosen === 0)
    if (chosen === 0) this.element.querySelectorAll("details[open]").forEach(menu => { menu.open = false })
  }

  // Enter in the label field would press the first button of the form, which sends the stories elsewhere.
  label() {
    if (!this.labelTarget.disabled) this.element.requestSubmit(this.labelTarget)
  }
}

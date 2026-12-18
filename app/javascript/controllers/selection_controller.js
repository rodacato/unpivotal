import { Controller } from "@hotwired/stimulus"

// The boxes of the rows belong to this form from afar, so it counts them on every change of the page. What is ticked
// is kept for the tab, so a reload or a visit that draws the board again does not untick it.
export default class extends Controller {
  static targets = ["count", "action"]
  static values = { none: String, one: String, other: String }

  connect() {
    this.key = `chosen:${this.element.action}`
    this.redrawn = () => this.restore()
    this.sent = () => sessionStorage.removeItem(this.key)
    // A send stopped to keep a draft leaves the boxes ticked, so they are remembered again.
    this.stopped = () => this.count()
    document.addEventListener("turbo:morph", this.redrawn)
    this.element.addEventListener("turbo:submit-start", this.sent)
    this.element.addEventListener("unpivotal:stopped", this.stopped)
    this.restore()
  }

  disconnect() {
    document.removeEventListener("turbo:morph", this.redrawn)
    this.element.removeEventListener("turbo:submit-start", this.sent)
    this.element.removeEventListener("unpivotal:stopped", this.stopped)
  }

  count() {
    const boxes = this.boxes().filter(box => box.checked)
    const chosen = boxes.length
    this.element.dataset.changesStory = boxes.map(box => box.value).join(",")
    this.countTarget.textContent = chosen === 0 ? this.noneValue : chosen === 1 ? this.oneValue : this.otherValue.replace("%{count}", chosen)
    this.actionTargets.forEach(button => { button.disabled = chosen === 0 })
    this.element.toggleAttribute("data-empty", chosen === 0)
    if (chosen === 0) this.element.querySelectorAll("details[open]").forEach(menu => { menu.open = false })
    this.remember(boxes)
  }

  // The bar goes away with its button, so the focus goes back to the first story that was chosen.
  clear() {
    const first = this.boxes().find(box => box.checked)
    this.boxes().forEach(box => { box.checked = false })
    this.count()
    first?.closest(".row")?.focus()
  }

  boxes() {
    return [...document.querySelectorAll(`input[form="${this.element.id}"]`)]
  }

  stored() {
    return JSON.parse(sessionStorage.getItem(this.key) || "[]")
  }

  restore() {
    const chosen = this.stored()
    this.boxes().forEach(box => { if (chosen.includes(box.value)) box.checked = true })
    this.count()
  }

  // Only what has a box on the page stays chosen: the bar counts and sends nothing else, so a closed panel drops it.
  remember(boxes) {
    if (boxes.length) sessionStorage.setItem(this.key, JSON.stringify(boxes.map(box => box.value)))
    else sessionStorage.removeItem(this.key)
  }
}

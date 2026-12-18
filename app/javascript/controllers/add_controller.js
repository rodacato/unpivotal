import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["cancel", "title"]

  cancel() {
    this.cancelTarget.click()
  }

  pointed() {
    this.byPointer = true
  }

  keyed() {
    this.byPointer = false
  }

  // A type or points chosen with the mouse send the cursor back to the title, where Enter saves. From the keyboard the
  // focus stays: the arrows of the points would lose their place.
  backToTitle(event) {
    if (!event.target.matches("select, [type=radio]")) return

    const pointed = this.byPointer
    this.byPointer = false
    if (pointed) this.titleTarget.focus()
  }

  // An opened fold gives its field the cursor, so what is typed next goes there and not to a key of the page.
  unfolded(event) {
    if (event.target.open) event.target.querySelector("input, textarea")?.focus()
  }
}

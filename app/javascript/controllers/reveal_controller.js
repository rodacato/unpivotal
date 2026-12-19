import { Controller } from "@hotwired/stimulus"

// The board scrolls sideways when its panels do not fit. The one just opened, or a new search, comes into view.
export default class extends Controller {
  static values = { of: String }

  connect() {
    this.show()
  }

  ofValueChanged(_now, before) {
    if (before !== undefined) this.show()
  }

  show() {
    this.element.scrollIntoView({ block: "nearest", inline: "nearest" })
  }
}

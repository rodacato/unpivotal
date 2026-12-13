import { Controller } from "@hotwired/stimulus"

// Takes the cursor when it appears. autofocus does not work for what a refresh adds to the page.
export default class extends Controller {
  connect() {
    this.element.focus()
  }
}

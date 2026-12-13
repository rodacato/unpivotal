import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["cancel"]

  cancel() {
    this.cancelTarget.click()
  }
}

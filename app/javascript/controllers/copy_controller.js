import { Controller } from "@hotwired/stimulus"
import { textFor } from "texts"

// Copies a text that is already on the page, and says so where it was asked for.
export default class extends Controller {
  static targets = ["text", "answer"]

  async copy() {
    try {
      await navigator.clipboard.writeText(this.textTarget.value)
      this.answerTarget.textContent = textFor("copied")
    } catch {
      this.textTarget.hidden = false
      this.textTarget.select()
      this.answerTarget.textContent = textFor("copy_from_here")
    }
  }
}

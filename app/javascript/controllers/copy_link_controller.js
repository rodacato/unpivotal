import { Controller } from "@hotwired/stimulus"
import { sayDone } from "notice"

// The #N of an open story copies the address of its page, as the ID did in Tracker. The page carries only the path,
// because no address of another host may appear in it (N1). Without the clipboard, the notice gives it to copy by hand.
export default class extends Controller {
  static values = { path: String, copied: String, byHand: String }

  async copy() {
    const address = new URL(this.pathValue, window.location.origin).href
    try {
      await navigator.clipboard.writeText(address)
      sayDone(this.copiedValue)
    } catch {
      sayDone(`${this.byHandValue} ${address}`)
    }
  }
}

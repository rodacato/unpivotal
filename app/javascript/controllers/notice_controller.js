import { Controller } from "@hotwired/stimulus"
import { startAgain } from "drafts"
import { animate } from "motion"

export default class extends Controller {
  static values = { event: Number, emptied: String, landed: String }

  close() {
    this.element.remove()
  }

  eventValueChanged() {
    this.empty()
    this.showLanding()
  }

  // A notice with no event, as one that says that nothing changed, can take the place of another without one.
  emptiedValueChanged() {
    this.empty()
  }

  // A refresh keeps what is written in every form. Only the one that was just saved starts again.
  empty() {
    const form = document.getElementById(this.emptiedValue)
    if (!form || startAgain(form)) return

    form.closest("details")?.removeAttribute("open")
    form.querySelectorAll("details[open]").forEach((fold) => fold.removeAttribute("open"))
    form.querySelector("[data-controller~=focus]")?.focus()
  }

  // A story that changed place is marked for a moment where it is now.
  showLanding() {
    const row = document.getElementById(this.landedValue)
    row?.scrollIntoView({ block: "nearest" })
    animate(row, [{ outlineColor: "#24292e" }, { outlineColor: "transparent" }], { duration: 1600, easing: "ease-in" })
  }
}

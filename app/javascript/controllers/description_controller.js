import { Controller } from "@hotwired/stimulus"

// A written description reads as markdown until Editar puts its field in the same place. Listo and Esc wait for the
// last save and show the markdown again; if that save failed, the field stays open with its text and Reintentar.
export default class extends Controller {
  static targets = ["editor", "field", "text"]

  toggle(event) {
    event.preventDefault()
    this.editorTarget.open ? this.finish() : this.edit()
  }

  escape(event) {
    if (event.key !== "Escape") return

    event.preventDefault()
    event.stopPropagation()
    this.finish()
  }

  edit() {
    // A floor, not a height, so the field still grows with its text (field-sizing in application.css).
    this.fieldTarget.style.minHeight = `${this.textTarget.offsetHeight}px`
    this.editorTarget.open = true
    this.fieldTarget.focus()
  }

  async finish() {
    const field = this.application.getControllerForElementAndIdentifier(this.fieldTarget, "autosave")
    await field?.save()
    if (field?.unsaved) return

    this.editorTarget.open = false
    this.editorTarget.querySelector("summary").focus()
  }
}

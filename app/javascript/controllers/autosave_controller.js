import { Controller } from "@hotwired/stimulus"
import { watch, forget } from "saving"
import { textFor } from "texts"

const PAUSE = 800

// The field's default value is always the text as the server has it. It survives in the copy of the page
// that Turbo keeps for the Back button, so an unsaved text is never taken for a saved one.
export default class extends Controller {
  static values = { url: String, field: String, status: String, preview: String }

  connect() {
    this.queue = Promise.resolve()
    this.warn = (event) => { if (this.unsaved) event.preventDefault() }
    window.addEventListener("beforeunload", this.warn)
    watch(this)
    if (this.unsaved) this.save()
  }

  disconnect() {
    this.save()
    window.removeEventListener("beforeunload", this.warn)
    forget(this)
  }

  get unsaved() {
    return this.element.value !== this.element.defaultValue
  }

  changed() {
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.save({ tidy: false }), PAUSE)
  }

  enter(event) {
    event.preventDefault()
    this.save()
  }

  // One at a time, so a slow answer never lands on top of a newer one.
  save({ tidy = true } = {}) {
    clearTimeout(this.timer)
    this.queue = this.queue.then(() => this.send(tidy))
    return this.queue
  }

  async send(tidy) {
    const text = this.element.value
    if (text === this.element.defaultValue) return

    this.say(textFor("saving"))
    try {
      const response = await fetch(this.urlValue, {
        method: "PATCH",
        redirect: "manual",
        headers: {
          "Content-Type": "application/json",
          Accept: "application/json",
          "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content
        },
        body: JSON.stringify({ field: this.fieldValue, text, was: this.element.defaultValue })
      })
      if (response.type === "opaqueredirect") return this.fail(textFor("session_ended"))

      const answer = await response.json()
      if (!response.ok) return this.fail(answer.message)

      // The server may tidy the text. The field shows it as it was saved, but never in the middle of writing.
      if (tidy && this.element.value === text) this.element.value = answer.text
      this.element.defaultValue = answer.text
      this.dispatch("saved")
      this.showSaved(answer.html)
      this.say(textFor("saved"))
    } catch {
      this.fail(textFor("failed_save"), true)
    }
  }

  say(text) {
    if (!this.status) return

    this.status.classList.remove("saved-problem")
    this.status.replaceChildren(text)
  }

  fail(text, canRetry = false) {
    if (!this.status) return

    this.status.classList.add("saved-problem")
    this.status.replaceChildren(text ?? textFor("not_saved"))
    if (!canRetry) return

    const retry = document.createElement("button")
    retry.type = "button"
    retry.className = "link"
    retry.textContent = textFor("retry")
    retry.addEventListener("click", () => this.save())
    this.status.append(" ", retry)
  }

  // The server renders the markdown and leaves out what the page must not run, so its HTML goes in as it comes.
  showSaved(html) {
    const preview = this.previewValue && document.querySelector(this.previewValue)
    if (preview && html !== undefined) preview.innerHTML = html
  }

  get status() {
    return document.querySelector(this.statusValue)
  }
}

import { Controller } from "@hotwired/stimulus"
import { watch, forget } from "saving"

const PAUSE = 800

export default class extends Controller {
  static values = { url: String, field: String, status: String }

  connect() {
    this.savedText = this.element.value
    this.queue = Promise.resolve()
    this.warn = (event) => { if (this.unsaved) event.preventDefault() }
    window.addEventListener("beforeunload", this.warn)
    watch(this)
  }

  disconnect() {
    clearTimeout(this.timer)
    window.removeEventListener("beforeunload", this.warn)
    forget(this)
  }

  get unsaved() {
    return this.element.value !== this.savedText
  }

  changed() {
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.save(), PAUSE)
  }

  enter(event) {
    event.preventDefault()
    this.save()
  }

  // One at a time, so a slow answer never lands on top of a newer one.
  save() {
    clearTimeout(this.timer)
    this.queue = this.queue.then(() => this.send())
    return this.queue
  }

  async send() {
    const text = this.element.value
    if (text === this.savedText) return

    this.say("Guardando…")
    try {
      const response = await fetch(this.urlValue, {
        method: "PATCH",
        redirect: "manual",
        headers: {
          "Content-Type": "application/json",
          Accept: "application/json",
          "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content
        },
        body: JSON.stringify({ field: this.fieldValue, text, was: this.savedText })
      })
      if (response.type === "opaqueredirect") return this.fail("No se guardó: tu sesión terminó. Copia tu texto y vuelve a entrar.")

      const answer = await response.json()
      if (!response.ok) return this.fail(answer.message)

      // The server may tidy the text. If nobody kept writing, the field shows it as it was saved.
      if (this.element.value === text) this.element.value = answer.text
      this.savedText = answer.text
      this.say("Guardado")
    } catch {
      this.fail("No se guardó. Tu texto sigue aquí.", true)
    }
  }

  say(text) {
    this.status.classList.remove("saved-problem")
    this.status.replaceChildren(text)
  }

  fail(text, canRetry = false) {
    this.status.classList.add("saved-problem")
    this.status.replaceChildren(text ?? "No se guardó.")
    if (!canRetry) return

    const retry = document.createElement("button")
    retry.type = "button"
    retry.className = "link"
    retry.textContent = "Reintentar"
    retry.addEventListener("click", () => this.save())
    this.status.append(" ", retry)
  }

  get status() {
    return document.querySelector(this.statusValue)
  }
}

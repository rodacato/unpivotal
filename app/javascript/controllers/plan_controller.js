import { Controller } from "@hotwired/stimulus"
import { stopForNote } from "drafts"

const LIFT = 5 // pixels that tell a drag from a click
const EDGE = 48 // pixels from the edge of a panel where it starts to scroll

// Moves a story with the mouse. A copy follows the pointer while the row itself opens the gap where it would land, and
// there it stays while the server answers. The Lugar line does the same from the keyboard.
export default class extends Controller {
  static targets = ["form", "question"]

  connect() {
    this.follow = this.follow.bind(this)
    this.drop = this.drop.bind(this)
    this.escape = this.escape.bind(this)
    this.goHome = this.goHome.bind(this)
  }

  disconnect() {
    this.letGo()
  }

  press(event) {
    if (event.button !== 0 || event.pointerType === "touch" || event.target.closest("button, input, select, textarea, .row-arrow")) return

    this.cancel()
    this.row = event.currentTarget
    this.pressed = true
    this.from = this.pointer = { x: event.clientX, y: event.clientY }
    window.addEventListener("pointermove", this.follow)
    window.addEventListener("pointerup", this.drop)
    window.addEventListener("pointercancel", this.goHome)
    window.addEventListener("keydown", this.escape)
  }

  // The browser would drag a link on its own, and cancel this one.
  refuseNative(event) {
    if (this.pressed) event.preventDefault()
  }

  follow(event) {
    this.pointer = { x: event.clientX, y: event.clientY }
    if (!this.copy) {
      if (Math.hypot(this.pointer.x - this.from.x, this.pointer.y - this.from.y) < LIFT) return
      this.lift()
    }
    this.copy.style.translate = `${this.pointer.x - this.from.x}px ${this.pointer.y - this.from.y}px`
    this.openGap()
  }

  lift() {
    const { left, top, width } = this.row.getBoundingClientRect()
    this.home = { parent: this.row.parentElement, next: this.row.nextSibling }
    this.copy = this.row.cloneNode(true)
    this.copy.removeAttribute("id")
    this.copy.removeAttribute("data-story")
    this.copy.classList.add("row-copy")
    Object.assign(this.copy.style, { left: `${left}px`, top: `${top}px`, width: `${width}px` })
    document.body.append(this.copy)
    this.row.dataset.gap = ""
    document.documentElement.dataset.dragging = ""
    this.scroll()
  }

  // The gap opens above the first row whose middle is under the pointer. Outside the panels it goes back home.
  openGap() {
    const panel = document.elementFromPoint(this.pointer.x, this.pointer.y)?.closest("[data-list]")
    if (!panel) return this.putBack()

    const rows = this.rowsOf(panel).filter((row) => row !== this.row)
    const next = rows.find((row) => this.pointer.y < row.getBoundingClientRect().top + row.offsetHeight / 2)
    const last = rows.at(-1)
    if (next) next.before(this.row)
    else if (last) this.endOf(last).after(this.row)
    else this.bodyOf(panel).insertBefore(this.row, this.bodyOf(panel).querySelector(".panel-empty, .week-fill"))
  }

  // Keeps scrolling while the pointer rests near the edge of a panel.
  scroll() {
    if (!this.copy) return

    const body = document.elementFromPoint(this.pointer.x, this.pointer.y)?.closest("[data-list]")?.querySelector(".panel-body")
    if (body) {
      const { top, bottom } = body.getBoundingClientRect()
      const past = Math.max(this.pointer.y - (bottom - EDGE), 0) - Math.max(top + EDGE - this.pointer.y, 0)
      const before = body.scrollTop
      body.scrollTop += past / 4
      if (body.scrollTop !== before) this.openGap()
    }
    this.frame = requestAnimationFrame(() => this.scroll())
  }

  drop() {
    if (!this.copy) return this.letGo()

    const { row, home } = this
    const moved = row.parentElement !== home.parent || row.nextSibling !== home.next
    this.letGo()
    this.skipClick()
    if (!moved) return
    if (stopForNote(row.dataset.story)) return this.putBack()

    const panel = row.closest("[data-list]")
    const form = this.formTarget
    form.action = row.dataset.url
    form.dataset.changesStory = row.dataset.story
    form.elements.list.value = panel.dataset.list
    form.elements.points.value = ""
    const rows = this.rowsOf(panel)
    form.elements.place.value = rows[rows.indexOf(row) - 1]?.dataset.story ?? "top"
    if (row.dataset.needsPoints !== undefined && panel.dataset.list !== "icebox") this.ask(row)
    else form.requestSubmit()
  }

  // A feature needs points to enter the plan, so the question waits under it, where it was dropped.
  ask(row) {
    const question = this.questionTarget.content.firstElementChild.cloneNode(true)
    const text = `¿Cuántos puntos para #${row.dataset.story}?`
    question.querySelector(".landing-text").textContent = text
    question.setAttribute("aria-label", text)
    row.after(question)
    question.scrollIntoView({ block: "nearest" })
    question.querySelector("button").focus({ preventScroll: true })
  }

  choose({ params }) {
    this.formTarget.elements.points.value = params.points
    this.formTarget.requestSubmit()
  }

  cancel() {
    if (this.element.querySelector(".landing")) this.undoDrop()
  }

  // When the server did not answer, or the session ended, the story did not move.
  answered({ detail: { success, fetchResponse } }) {
    if (!success || new URL(fetchResponse.response.url).pathname === document.body.dataset.loginPath) this.undoDrop()
  }

  undoDrop() {
    this.element.querySelector(".landing")?.remove()
    this.putBack()
  }

  escape(event) {
    if (event.key === "Escape") this.goHome()
  }

  goHome() {
    if (this.copy) {
      this.putBack()
      this.skipClick()
    }
    this.letGo()
  }

  putBack() {
    if (this.home) this.home.parent.insertBefore(this.row, this.home.next)
  }

  letGo() {
    cancelAnimationFrame(this.frame)
    window.removeEventListener("pointermove", this.follow)
    window.removeEventListener("pointerup", this.drop)
    window.removeEventListener("pointercancel", this.goHome)
    window.removeEventListener("keydown", this.escape)
    this.copy?.remove()
    this.copy = null
    delete this.row?.dataset.gap
    this.pressed = false
    delete document.documentElement.dataset.dragging
  }

  // Letting go over a link would open it.
  skipClick() {
    const skip = (event) => { event.preventDefault(); event.stopPropagation() }
    window.addEventListener("click", skip, { capture: true, once: true })
    setTimeout(() => window.removeEventListener("click", skip, true))
  }

  rowsOf(panel) {
    return [...panel.querySelectorAll("[data-story]")]
  }

  bodyOf(panel) {
    return panel.querySelector(".panel-body")
  }

  // An open story is drawn under its row.
  endOf(row) {
    return row.nextElementSibling?.matches(".story") ? row.nextElementSibling : row
  }
}

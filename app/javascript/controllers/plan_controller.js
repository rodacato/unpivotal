import { Controller } from "@hotwired/stimulus"
import { stopForDraft } from "drafts"
import { focusAfterVisit } from "keyboard"
import { textFor } from "texts"

const LIFT = 5 // pixels that tell a drag from a click
const EDGE = 48 // pixels from the edge of a panel where it starts to scroll
// The order of Current, as Stories::Domain::Lists::STATE_ORDER keeps it. A story from another list arrives unstarted.
const STATE_ORDER = ["accepted", "delivered", "finished", "started", "unstarted"]
const rankOf = (row) => STATE_ORDER.indexOf(row.dataset.state ?? "unstarted")

// Moves a story with the mouse. A copy follows the pointer while the row itself opens the gap where it would land, and
// there it stays while the server answers. The Lugar line does the same from the keyboard.
export default class extends Controller {
  static targets = ["form", "question", "said"]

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
    if (event.button !== 0 || event.pointerType === "touch" || event.target.closest("button, input, select, textarea, .dialog-backdrop")) return

    this.giveBack()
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
    this.home = { parent: this.row.parentElement, next: this.row.nextSibling, ...this.placeOf(this.row) }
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

    const rows = this.peersOf(panel, this.row).filter((row) => row !== this.row)
    const next = rows.find((row) => this.pointer.y < row.getBoundingClientRect().top + row.offsetHeight / 2)
    const last = rows.at(-1)
    if (next) next.before(this.row)
    else if (last) this.endOf(last).after(this.row)
    else this.intoEmptyGroup(panel)
  }

  // No story of its state is in the panel: it goes where that state begins, before the first of a later one.
  intoEmptyGroup(panel) {
    const later = this.rowsOf(panel).find((row) => row !== this.row && rankOf(row) > rankOf(this.row))
    if (later) later.before(this.row)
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
    this.letGo()
    this.skipClick()
    this.land(row, home)
  }

  // Espacio takes the story in focus, ↑ and ↓ carry it inside its panel, and Espacio lets it go there. Esc puts it back.
  // x marks the box of the row, which starts a selection; while one is going on, Espacio marks it too instead.
  // Any other key, or one on another row, puts a taken story back first: only the row that holds it can let it go.
  key(event) {
    const row = event.target
    if (event.ctrlKey || event.metaKey || event.altKey) return

    const holding = this.taken === row
    if (this.taken && !(holding && [" ", "Enter", "ArrowUp", "ArrowDown", "Escape"].includes(event.key))) this.giveBack()
    if (!row.matches?.(".row")) return

    if (holding && (event.key === " " || event.key === "Enter")) {
      event.preventDefault()
      this.letDown()
    } else if (event.key === "x" && !event.shiftKey) {
      event.preventDefault()
      row.querySelector(".row-check")?.click()
    } else if (event.key === " ") {
      event.preventDefault()
      const box = row.querySelector(".row-check")
      if (box && document.querySelector(".row-check:checked")) return box.click()
      if (row.dataset.story && !row.nextElementSibling?.matches(".story")) this.take(row)
    } else if (holding && (event.key === "ArrowUp" || event.key === "ArrowDown")) {
      event.preventDefault()
      this.carry(row, event.key === "ArrowUp" ? -1 : 1)
    } else if (holding && event.key === "Escape") {
      event.preventDefault()
      this.giveBack()
      row.focus()
    }
  }

  // The taken story goes back to where it was, untouched.
  giveBack() {
    const row = this.taken
    if (!row) return

    this.row = row
    this.putBack()
    this.taken = null
    delete row.dataset.taken
  }

  take(row) {
    this.cancel()
    this.row = this.taken = row
    this.home = { parent: row.parentElement, next: row.nextSibling, ...this.placeOf(row) }
    row.dataset.taken = ""
    this.say(textFor("taken", { number: row.dataset.number }))
  }

  carry(row, step) {
    const rows = this.peersOf(row.closest("[data-list]"), row)
    const other = rows[rows.indexOf(row) + step]
    if (!other) return

    if (step < 0) other.before(row)
    else this.endOf(other).after(row)
    row.focus()
    row.scrollIntoView({ block: "nearest" })
  }

  letDown() {
    const row = this.taken
    this.taken = null
    delete row.dataset.taken
    row.focus()
    this.byKeyboard = true
    this.land(row, this.home)
    this.byKeyboard = false
  }

  say(text) {
    if (this.hasSaidTarget) this.saidTarget.textContent = text
  }

  land(row, home) {
    this.keeping = this.byKeyboard ? row.id : null
    const { panel, after } = this.placeOf(row)
    if (panel === home.panel && after === home.after) return this.putBack()
    if (stopForDraft(row.dataset.story)) return this.putBack()

    const form = this.formTarget
    form.action = row.dataset.url
    form.dataset.changesStory = row.dataset.story
    form.elements.list.value = panel.dataset.list
    form.elements.points.value = ""
    form.elements.place.value = after ?? "top"
    if (row.dataset.needsPoints !== undefined && panel.dataset.list !== "icebox") this.ask(row)
    else this.send()
  }

  // A story let go from the keyboard keeps the focus once the board is drawn again, and only then.
  send() {
    if (this.keeping) {
      const id = this.keeping
      focusAfterVisit(() => document.getElementById(id))
    }
    this.formTarget.requestSubmit()
  }

  // A feature needs points to enter the plan, so the question waits under it, where it was dropped.
  ask(row) {
    const question = this.questionTarget.content.firstElementChild.cloneNode(true)
    const text = textFor("how_many_points", { number: row.dataset.number })
    question.querySelector(".landing-text").textContent = text
    question.setAttribute("aria-label", text)
    row.after(question)
    question.scrollIntoView({ block: "nearest" })
    question.querySelector("button").focus({ preventScroll: true })
  }

  choose({ params }) {
    this.formTarget.elements.points.value = params.points
    this.send()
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
    this.keeping = null
    focusAfterVisit(null)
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

  // The panel of a row and the story above it, which is what the server is told.
  placeOf(row) {
    const panel = row.closest("[data-list]")
    const rows = this.rowsOf(panel)
    return { panel, after: rows[rows.indexOf(row) - 1]?.dataset.story }
  }

  rowsOf(panel) {
    return [...panel.querySelectorAll("[data-story]")]
  }

  // Current is ordered by state, so a story moves only among those of its own state there.
  peersOf(panel, row) {
    const rows = this.rowsOf(panel)
    return panel.dataset.list === "current" ? rows.filter((other) => rankOf(other) === rankOf(row)) : rows
  }

  bodyOf(panel) {
    return panel.querySelector(".panel-body")
  }

  // An open story is drawn under its row.
  endOf(row) {
    return row.nextElementSibling?.matches(".story") ? row.nextElementSibling : row
  }
}

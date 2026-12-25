import { Controller } from "@hotwired/stimulus"

const PAUSE = 200

// The project menu, narrowed by what is written in it. Projects, pages and actions are already on the page and are only
// hidden; the stories come from the server. The focus is the choice: ↑ and ↓ move it, and from the field Enter opens the
// first match, which is marked. The spaces that the owner is not in come folded, and all open while something is written.
export default class extends Controller {
  static targets = ["form", "text", "item", "group", "fold", "stories", "none", "foot"]

  connect() {
    this.clear()
  }

  disconnect() {
    clearTimeout(this.waiting)
  }

  // On a touch screen the keyboard would cover the list, so there it waits for a touch on the field.
  toggled(event) {
    if (event.newState === "closed") this.clear()
    else if (!matchMedia("(pointer: coarse)").matches) this.textTarget.focus()
  }

  close() {
    this.element.hidePopover()
  }

  clear() {
    this.textTarget.value = ""
    this.narrowed = true
    this.write()
  }

  write() {
    clearTimeout(this.waiting)
    this.opening = null
    if (this.asksForStories) this.waiting = setTimeout(() => this.formTarget.requestSubmit(), PAUSE)
    this.show()
  }

  // Also after each answer, which can arrive when its text is no longer there.
  show() {
    if (!this.asksForStories) this.storiesTarget.replaceChildren()
    const words = plain(this.text).split(" ").filter(Boolean)
    this.itemTargets.filter((item) => "words" in item.dataset).forEach((item) => {
      const known = plain(item.dataset.words)
      item.hidden = words.length ? !words.every((word) => known.includes(word)) : "onlyFound" in item.dataset
    })
    this.groupTargets.forEach((group) => { group.hidden = !group.querySelector("[data-finder-target=item]:not([hidden])") })
    if (words.length || this.narrowed) this.foldTargets.forEach((fold) => { fold.open = words.length > 0 })
    this.narrowed = words.length > 0
    this.footTarget.hidden = words.length > 0
    this.storiesTarget.toggleAttribute("data-stale", !this.answered)

    const items = this.items
    this.itemTargets.forEach((item) => item.toggleAttribute("data-first", words.length > 0 && item === items[0]))
    this.noneTarget.hidden = words.length === 0 || items.length > 0 || (this.asksForStories && !this.answered)
    if (this.opening && this.answered) this.open()
  }

  // Enter before the stories arrive waits for them, unless the text changes.
  open() {
    if (!this.text) return

    const first = this.items[0]
    this.opening = !first && this.asksForStories && !this.answered
    first?.click()
  }

  // A refresh never replaces what is being written, but it can translate the rest of the field.
  keep(event) {
    if (event.target === this.textTarget && event.detail.attributeName === "value") event.preventDefault()
  }

  key(event) {
    if (event.isComposing || event.ctrlKey || event.metaKey || event.altKey) return

    const inText = event.target === this.textTarget
    if (event.key === "Escape") this.act(event, () => this.close())
    else if (event.key === "ArrowDown") this.act(event, () => this.move(1))
    else if (event.key === "ArrowUp") this.act(event, () => this.move(-1))
    else if (event.key === "Enter" && inText) this.act(event, () => this.open())
    else if (!inText && (event.key === "Backspace" || (event.key.length === 1 && event.key !== " "))) this.writeOn(event)
  }

  // A letter typed on an item goes on writing in the field, and never reaches the keys of the page.
  writeOn(event) {
    event.stopPropagation()
    this.textTarget.focus()
  }

  move(step) {
    const stops = this.text ? this.items : this.stops
    const at = stops.indexOf(document.activeElement)
    const next = (at === -1 && this.text ? 0 : at) + step
    if (next < 0) this.textTarget.focus()
    else stops[Math.min(next, stops.length - 1)]?.focus()
  }

  act(event, action) {
    event.preventDefault()
    action()
  }

  // What can be chosen now. Stories found for an earlier text cannot.
  get items() {
    return this.itemTargets.filter((item) => !item.closest("[hidden], [data-stale], details:not([open])"))
  }

  // With nothing written, the line of a folded space is one more stop, where Enter opens it.
  get stops() {
    const items = this.items
    return [...this.element.querySelectorAll("summary, [data-finder-target=item]")].filter((stop) => stop.matches("summary") || items.includes(stop))
  }

  get text() {
    return this.textTarget.value.trim().replace(/\s+/g, " ")
  }

  // One letter is in almost every story, but one digit can be the number of one.
  get asksForStories() {
    return this.text.length > 1 || /^\d$/.test(this.text)
  }

  get answered() {
    return this.storiesTarget.querySelector("[data-text]")?.dataset.text === this.text
  }
}

function plain(text) {
  return text.normalize("NFD").replace(/\p{M}/gu, "").toLowerCase()
}

import { Controller } from "@hotwired/stimulus"

// Drags an unstarted story to another place. The server decides and draws the plan again.
export default class extends Controller {
  static targets = ["form"]

  pick(event) {
    this.row = event.currentTarget
    this.row.dataset.dragged = ""
    event.dataTransfer.effectAllowed = "move"
    event.dataTransfer.setData("text/plain", `#${this.row.dataset.story}`)
  }

  over(event) {
    if (!this.row) return

    event.preventDefault()
    this.mark(this.spotIn(event.currentTarget, event.clientY))
  }

  leave(event) {
    if (!event.currentTarget.contains(event.relatedTarget)) this.mark(null)
  }

  let() {
    this.mark(null)
    delete this.row?.dataset.dragged
    this.row = null
  }

  drop(event) {
    if (!this.row) return

    event.preventDefault()
    const panel = event.currentTarget
    const { previous } = this.spotIn(panel, event.clientY)
    const form = this.formTarget
    form.action = this.row.dataset.url
    form.elements.list.value = panel.dataset.list
    form.elements.place.value = previous?.dataset.story ?? panel.dataset.firstPlace
    const stays = form.elements.place.value === this.row.dataset.story
    this.let()
    if (!stays) form.requestSubmit()
  }

  // The rows above and below the pointer. Work in progress has no place to choose, so it is not one of them.
  spotIn(panel, y) {
    const rows = [...panel.querySelectorAll("[data-story]")].filter((row) => row !== this.row)
    const index = rows.findIndex((row) => y < row.getBoundingClientRect().top + row.offsetHeight / 2)
    const next = rows[index]
    return { previous: index === -1 ? rows.at(-1) : rows[index - 1], next }
  }

  mark(spot) {
    this.element.querySelectorAll("[data-drop]").forEach((row) => delete row.dataset.drop)
    if (spot?.next) spot.next.dataset.drop = "before"
    else if (spot?.previous) spot.previous.dataset.drop = "after"
  }
}

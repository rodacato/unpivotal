import { SAVING } from "failed_saves"

// The keys of the shortcuts screen (rule 38). A key never acts while something is being written, nor with Ctrl, Cmd or Alt,
// so the browser's own shortcuts and every field keep working. The one exception is Cmd+K, or Ctrl+K outside a Mac, which
// opens the project menu from anywhere. On a Mac, Ctrl+K stays with the field, where it deletes to the end of the line.
//
// Each story is one stop of Tab: from a row, Tab goes to the next row, or into the story opened under it. Enter opens a
// story in place and Esc closes it. What each other key does is named on the page itself, in data-shortcut.

const WRITING = "input:not([type=checkbox]):not([type=radio]):not([type=button]):not([type=submit]):not([type=hidden]), textarea, select, [contenteditable]"
const FOCUSABLE = "a[href], button:not([disabled]), input:not([disabled]):not([type=hidden]):not([tabindex='-1']), select:not([disabled]), textarea:not([disabled]), summary, [tabindex]:not([tabindex='-1'])"
// A row of the summary is read and not worked on: it takes no focus, so there its links are the stops.
const STOP = ".row[tabindex]"
const MAC = /Mac|iPhone|iPad/.test(navigator.platform)
const PANEL_KEYS = { C: "current", B: "backlog", I: "icebox", D: "done", E: "epics" }

// What gets the focus once the page that a key asked for is drawn. A visit that never came, stopped to keep a draft or
// cut off, leaves nothing behind for a later page: the wish lasts a few seconds.
const WAIT = 5000
let focusNext = null

export function focusAfterVisit(find) {
  focusNext = find && { find, until: Date.now() + WAIT }
}

document.addEventListener("turbo:load", () => {
  const next = focusNext
  focusNext = null
  if (next && Date.now() <= next.until) next.find()?.focus()
})
document.addEventListener("unpivotal:visit-ended", () => focusAfterVisit(null))

document.addEventListener("keydown", (event) => {
  if (event.defaultPrevented || event.isComposing) return
  if (isFinderKey(event)) return toggleFinder(event)
  if (event.ctrlKey || event.metaKey || event.altKey) return
  if (event.key === "Tab") return tab(event)
  if (event.key === "Escape" && (keepWorking(event) || dismiss(event))) return
  if (event.target.closest?.(WRITING) || document.querySelector(`dialog[open], [aria-modal=true], ${SAVING}`)) return

  const row = event.target.closest?.(".row")
  if (event.key === "Enter" && row === event.target) return act(event, () => openOrClose(row))
  if (event.key === "Escape") return closeOpen(event)
  if (event.key === "?") return act(event, () => help().showModal())
  if (event.key === "p") return toggleFinder(event)
  if (PANEL_KEYS[event.key]) return act(event, () => goToPanel(PANEL_KEYS[event.key]))

  const target = shown(`[data-shortcut="${CSS.escape(event.key)}"]`)
  if (target) act(event, () => (target.matches(WRITING) ? target.focus() : target.click()))
})

function isFinderKey(event) {
  const held = MAC ? event.metaKey && !event.ctrlKey : event.ctrlKey && !event.metaKey
  return held && !event.altKey && !event.shiftKey && event.key.toLowerCase() === "k"
}

// The field takes the focus at once: the menu says that it opened a moment later, and a letter typed in between would go
// to the text that was being written. Closing it returns the focus to where it was.
function toggleFinder(event) {
  const finder = document.getElementById("switcher")
  if (!finder || document.querySelector("dialog[open], [aria-modal=true]")) return

  act(event, () => {
    if (event.repeat) return
    finder.togglePopover()
    if (finder.matches(":popover-open")) finder.querySelector("#finder-text").focus()
  })
}

// From inside a closed row, Tab skips its buttons; coming into a row from elsewhere, it stops on the row itself. An open
// story is being worked on, so its row's buttons, its step among them, are stops of their own.
function tab(event) {
  const from = event.target.closest?.(STOP)
  const all = [...document.querySelectorAll(FOCUSABLE)].filter(visible)
  const at = all.indexOf(event.target)
  if (at === -1) return

  const step = event.shiftKey ? -1 : 1
  const skipping = from && !isOpen(from)
  let next = all[at + step]
  while (next && skipping && from.contains(next)) next = all[all.indexOf(next) + step]
  const row = next?.closest(STOP)
  if (row && row !== next && row !== from && !isOpen(row)) next = row
  if (!next || (!from && !row) || next === all[at + step]) return

  event.preventDefault()
  next.focus()
}

function openOrClose(row) {
  const opener = closerOf(row) ?? row.querySelector(".row-title")
  if (!opener) return

  if (opener.matches("[aria-expanded]")) focusAfterVisit(() => document.getElementById(row.id))
  opener.click()
}

// The Cerrar of the story drawn under its row, when it is open. It returns the focus to the row.
function closerOf(row) {
  const story = row?.nextElementSibling
  return story?.matches(".story") ? story.querySelector("[data-closes-story]") : null
}

// The description is left out: it opens and closes on its own, after its save.
const FOLDED_FORM = "details:has(> form):not([data-description-target]), details.menu, details.selection-more"

// A folded form takes the focus in its field once opened, so what is typed next never reaches a key of the page.
document.addEventListener("click", (event) => {
  const folded = event.target.closest?.("summary")?.parentElement
  if (event.defaultPrevented || !folded?.matches(FOLDED_FORM)) return

  setTimeout(() => {
    if (folded.open) [...folded.querySelectorAll(WRITING)].find(visible)?.focus()
  })
})

// Esc answers the question of Finish as its Seguir trabajando does.
function keepWorking(event) {
  const way = document.querySelector("[data-keeps-working]")
  if (way) act(event, () => way.click())
  return way !== null
}

// The focus goes back to the Finish that asked.
document.addEventListener("click", (event) => {
  const finish = event.target.closest?.("[data-keeps-working]")?.dataset.keepsWorking
  if (finish) focusAfterVisit(() => shown(`form[action="${CSS.escape(finish)}"] button`))
})

// Esc folds the form the focus is in, or that its summary opened, and keeps what was written there.
function dismiss(event) {
  const target = event.target
  const form = target.closest?.("form")
  // The menus of the selection are inside its form, and not around it.
  const folded = target.closest?.("details.selection-more") ??
    (form ? (form.closest("details.menu") ?? form.parentElement) : target.closest?.("summary")?.parentElement)
  if (folded?.matches(FOLDED_FORM) && folded.open) {
    act(event, () => {
      folded.open = false
      folded.querySelector(":scope > summary").focus()
    })
    return true
  }

  return leave(event, form)
}

// A form with a way out, such as a reason to reject, takes it only while nothing is written: leaving would lose the text.
function leave(event, form) {
  const way = form?.querySelector("[data-dismiss]")
  if (!way) return false

  const written = [...form.querySelectorAll(WRITING)].some((field) => field.value?.trim())
  const row = form.closest(".story")?.previousElementSibling
  act(event, () => {
    if (written) return
    if (row) focusAfterVisit(() => document.getElementById(row.id))
    way.click()
  })
  return true
}

// Adding a label or a task, or taking a label away, leaves the focus in its field, so the next one is typed at once.
// The field of the tasks is folded under its bar, which is opened again in case the new page closed it.
document.addEventListener("submit", (event) => {
  const form = event.target
  const field = form.matches?.(".task-add-form") ? form.querySelector(".task-new") : form.closest?.(".labels")?.querySelector(".label-field")
  if (!field || event.defaultPrevented) return

  focusAfterVisit(() => {
    const again = document.getElementById(field.id)
    again?.closest("details")?.setAttribute("open", "")
    return again
  })
})

// The points of a row leave it once chosen, so the focus goes back to the row instead of the page.
document.addEventListener("submit", (event) => {
  const row = event.target.closest?.(".row-estimate")?.closest(".row[id]")
  if (row && !event.defaultPrevented) focusAfterVisit(() => document.getElementById(row.id))
})

// Esc closes the story that is open where the focus is. Dialogs and forms close themselves before this.
function closeOpen(event) {
  const story = event.target.closest?.(".story")
  const row = story ? story.previousElementSibling : event.target.closest?.(".row")
  const closer = closerOf(row)
  if (closer) act(event, () => closer.click())
}

// A panel that is in view gets the focus; one that is not is opened first, from the sidebar or the rail.
function goToPanel(name) {
  const panel = document.getElementById(`panel-${name}`)
  if (panel && visible(panel)) return focusPanel(panel)

  const opener = shown(`[data-panel="${name}"]`)
  if (!opener) return

  focusAfterVisit(() => {
    const opened = document.getElementById(`panel-${name}`)
    return opened && (opened.querySelector(".row") ?? opened)
  })
  opener.click()
}

function focusPanel(panel) {
  const first = [...panel.querySelectorAll(".row")].find(visible) ?? panel
  first.focus()
  first.scrollIntoView({ block: "nearest" })
}

// A question asked inside a row, such as finishing with tasks open, is open as the story is.
function isOpen(row) {
  return closerOf(row) !== null || row.querySelector("[aria-modal=true]") !== null
}

function help() {
  return document.getElementById("shortcuts")
}

function act(event, action) {
  event.preventDefault()
  action()
}

function shown(selector) {
  return [...document.querySelectorAll(selector)].find(visible)
}

function visible(element) {
  return element.getClientRects().length > 0 && !element.closest("[inert], dialog:not([open])")
}

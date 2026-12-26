import { sayProblem } from "notice"
import { textFor } from "texts"

const DRAFTS = { "note-text": "unsaved_note", "block-reason": "unsaved_block", "task-text": "unsaved_tasks" }

// What leaves the page, a story or a whole panel, takes every field in it. One that saves on its own is saved before any visit.
// What is discarded on purpose does not count.
export function stopForWriting(leaving, discarded = null) {
  const field = leaving && [...leaving.querySelectorAll("input[type=text], textarea")]
    .find((each) => !discarded?.contains(each) && !each.matches("[data-controller~=autosave]") && each.value.trim() && each.value !== each.defaultValue)
  if (!field) return false

  goBackTo(field)
  return true
}

// Says that a field has something unsaved, and leaves the cursor in it, whatever hides it.
export function goBackTo(field) {
  const number = field.closest(".story")?.querySelector(".number-text, .number")?.textContent
  sayProblem(textFor("unsaved_text", { place: number ?? field.closest(".panel")?.ariaLabel ?? "" }))
  for (let folded = field.closest("details"); folded; folded = folded.parentElement.closest("details")) folded.open = true
  showPanelOf(field)
  field.focus()
}

// A narrow window shows one panel, and a text in a hidden one cannot take the cursor. Its panel is shown here and not with a
// visit, which without a connection would lose the text. The address and the links follow, so neither a refresh nor the next
// click hides it again, and Turbo is told, so Back finds the text.
function showPanelOf(field) {
  if (field.getClientRects().length > 0) return

  const panel = field.closest(".board > .panel")
  const way = panel && document.querySelector(`.sidebar-one [data-panel="${panel.id.replace("panel-", "")}"]`)
  if (!way || way.getClientRects().length === 0) return

  document.querySelector(".board > .panel[data-focused]")?.removeAttribute("data-focused")
  panel.dataset.focused = ""
  document.querySelectorAll("a[href*='focus=']").forEach((link) => {
    if (link.closest(".sidebar-one, #panel-menu")) mark(link, link.href === way.href)
    else link.href = link.href.replace(/([?&]focus=)\w+/, `$1${way.dataset.panel}`)
  })
  history.replaceState(history.state, "", way.href)
  window.Turbo.session.view.lastRenderedLocation = new URL(way.href)
}

function mark(link, current) {
  if (current) link.setAttribute("aria-current", "true")
  else link.removeAttribute("aria-current")
}

// What a form had when it was sent, so what is written or chosen while it is on its way is not taken for what was saved.
const sent = new WeakMap()
const CHOSEN = "[type=checkbox], [type=radio]"
const heldBy = (field) => field.matches(CHOSEN) ? field.checked : field.value
const fieldsOf = (form) => new Map([...form.querySelectorAll(`input:is([type=text], ${CHOSEN}), select, textarea`)].map((field) => [field, heldBy(field)]))

export function rememberSent(form) {
  sent.set(form, fieldsOf(form))
}

// Empties a form that was saved, but not what was written or chosen in it since. Answers whether something was. A notice can ask twice
// for the same form, so what an empty one holds counts from then on as what was sent.
export function startAgain(form) {
  const before = sent.get(form)
  const since = [...fieldsOf(form)].filter(([field, held]) => before?.has(field) && before.get(field) !== held)
  form.reset()
  rememberSent(form)
  since.forEach(([field, held]) => { field[field.matches(CHOSEN) ? "checked" : "value"] = held })
  return since.length > 0
}

// A change of state or place can take a story off the page, and what was being written in it. Says so and answers true.
export function stopForDraft(story) {
  for (const [name, problem] of Object.entries(DRAFTS)) {
    const field = document.getElementById(`${name}-${story}`)
    if (!field?.value.trim()) continue

    sayProblem(textFor(problem, { number: field.dataset.number }))
    field.closest("details")?.setAttribute("open", "")
    field.focus()
    return true
  }
  return false
}

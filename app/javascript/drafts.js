import { sayProblem } from "notice"
import { textFor } from "texts"

const DRAFTS = { "note-text": "unsaved_note", "block-reason": "unsaved_block", "task-text": "unsaved_tasks" }

// What leaves the page, a story or a whole panel, takes every field in it. One that saves on its own is saved before any visit.
// What is discarded on purpose does not count.
export function stopForWriting(leaving, discarded = null) {
  const field = leaving && [...leaving.querySelectorAll("input[type=text], textarea")]
    .find((each) => !discarded?.contains(each) && !each.matches("[data-controller~=autosave]") && each.value.trim() && each.value !== each.defaultValue)
  if (!field) return false

  const number = field.closest(".story")?.querySelector(".number-text, .number")?.textContent
  sayProblem(textFor("unsaved_text", { place: number ?? field.closest(".panel")?.ariaLabel ?? "" }))
  for (let folded = field.closest("details"); folded; folded = folded.parentElement.closest("details")) folded.open = true
  field.focus()
  return true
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

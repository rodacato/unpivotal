import { sayProblem } from "notice"
import { textFor } from "texts"

const DRAFTS = { "note-text": "unsaved_note", "block-reason": "unsaved_block", "task-text": "unsaved_tasks" }

// Closing an open story takes every field in it off the page. One that saves on its own is saved before any visit.
export function stopForWriting(story) {
  const open = document.getElementById(`open-${story}`)
  const field = open && [...open.querySelectorAll("input[type=text], textarea")]
    .find((each) => !each.matches("[data-controller~=autosave]") && each.value.trim() && each.value !== each.defaultValue)
  if (!field) return false

  const number = open.querySelector(".number-text, .number")?.textContent ?? ""
  sayProblem(textFor("unsaved_text", { number }))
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

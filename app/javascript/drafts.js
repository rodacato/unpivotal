import { sayProblem } from "notice"

const DRAFTS = {
  "note-text": (number) => `Tienes una nota sin guardar en #${number}. Guárdala o bórrala, y sigue.`,
  "block-reason": (number) => `Tienes un bloqueo sin guardar en #${number}. Guárdalo o bórralo, y sigue.`,
  "task-text": (number) => `Tienes tareas sin guardar en #${number}. Guárdalas o bórralas, y sigue.`
}

// Closing an open story takes every field in it off the page. One that saves on its own is saved before any visit.
export function stopForWriting(story) {
  const open = document.getElementById(`open-${story}`)
  const field = open && [...open.querySelectorAll("input[type=text], textarea")]
    .find((each) => !each.matches("[data-controller~=autosave]") && each.value.trim() && each.value !== each.defaultValue)
  if (!field) return false

  const number = open.previousElementSibling?.querySelector(".number")?.textContent ?? ""
  sayProblem(`Tienes texto sin guardar en ${number}. Guárdalo o bórralo, y sigue.`)
  for (let folded = field.closest("details"); folded; folded = folded.parentElement.closest("details")) folded.open = true
  field.focus()
  return true
}

// A change of state or place can take a story off the page, and what was being written in it. Says so and answers true.
export function stopForDraft(story) {
  for (const [name, problem] of Object.entries(DRAFTS)) {
    const field = document.getElementById(`${name}-${story}`)
    if (!field?.value.trim()) continue

    sayProblem(problem(field.dataset.number))
    field.closest("details")?.setAttribute("open", "")
    field.focus()
    return true
  }
  return false
}

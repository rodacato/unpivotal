import { sayProblem } from "notice"

const DRAFTS = {
  "note-text": (number) => `Tienes una nota sin guardar en #${number}. Guárdala o bórrala, y sigue.`,
  "block-reason": (number) => `Tienes un bloqueo sin guardar en #${number}. Guárdalo o bórralo, y sigue.`,
  "task-text": (number) => `Tienes tareas sin guardar en #${number}. Guárdalas o bórralas, y sigue.`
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

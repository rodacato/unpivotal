import { sayProblem } from "notice"

const DRAFTS = {
  "note-text": (story) => `Tienes una nota sin guardar en #${story}. Guárdala o bórrala, y sigue.`,
  "block-reason": (story) => `Tienes un bloqueo sin guardar en #${story}. Guárdalo o bórralo, y sigue.`
}

// A change of state or place can take a story off the page, and what was being written in it. Says so and answers true.
export function stopForDraft(story) {
  for (const [name, problem] of Object.entries(DRAFTS)) {
    const field = document.getElementById(`${name}-${story}`)
    if (!field?.value.trim()) continue

    sayProblem(problem(story))
    field.closest("details")?.setAttribute("open", "")
    field.focus()
    return true
  }
  return false
}

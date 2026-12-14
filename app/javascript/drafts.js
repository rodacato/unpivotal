import { sayProblem } from "notice"

// A change of state or place can take a story off the page, and its unsaved note with it. Says so and answers true.
export function stopForNote(story) {
  const note = document.getElementById(`note-text-${story}`)
  if (!note?.value.trim()) return false

  sayProblem(`Tienes una nota sin guardar en #${story}. Guárdala o bórrala, y sigue.`)
  note.focus()
  return true
}

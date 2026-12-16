import "@hotwired/turbo-rails"
import "controllers"
import { saveEverything } from "saving"
import { sayProblem } from "notice"
import { stopForDraft } from "drafts"

// A refresh changes the page in place. It never replaces a text that someone may be writing.
document.addEventListener("turbo:before-morph-element", (event) => {
  const { target, detail } = event
  if (!detail.newElement || !target.matches("[data-keeps-draft]")) return

  const untouched = target.matches("[data-controller~=autosave]") && target !== document.activeElement && target.value === target.defaultValue
  if (!untouched) event.preventDefault()
})

// Nor does it close a correction that is open.
document.addEventListener("turbo:before-morph-attribute", (event) => {
  if (event.target.matches("details") && event.detail.attributeName === "open") event.preventDefault()
})

// The button of a step becomes the next step in the same place, so the second click of a double click is ignored.
document.addEventListener("click", (event) => {
  if (event.detail > 1 && event.target.closest(".step")) event.preventDefault()
}, true)

// A text saves before the page asks for anything else. If it cannot be saved, the page stays, and who asked is told.
document.addEventListener("turbo:before-fetch-request", async (event) => {
  const saving = saveEverything()
  if (!saving) return

  event.preventDefault()
  if (await saving) event.detail.resume()
  else event.target.dispatchEvent(new CustomEvent("unpivotal:stopped"))
})

// A selection changes several stories, so it names them all, separated by commas.
document.addEventListener("submit", (event) => {
  const { changesStory } = event.target.dataset
  if (changesStory && changesStory.split(",").some(stopForDraft)) event.preventDefault()
}, true)

// What is too large never reaches a page that could explain it. What was written stays.
document.addEventListener("turbo:before-fetch-response", (event) => {
  const { response } = event.detail.fetchResponse
  if (response.status !== 413) return

  event.preventDefault()
  sayProblem("No se guardó: es demasiado grande. El límite es 1 MB, y 10 MB para un tablero.")
})

// When the session ended, the answer to a form is the login page. Drawing it would lose what was written.
document.addEventListener("turbo:before-fetch-response", (event) => {
  const { response } = event.detail.fetchResponse
  const form = event.target.closest("form:not([data-ends-session])")
  if (!form || !response.redirected || new URL(response.url).pathname !== document.body.dataset.loginPath) return

  event.preventDefault()
  sayProblem("No se guardó: tu sesión terminó. Copia tu texto y vuelve a entrar.")
})

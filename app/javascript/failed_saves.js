import { sayProblem } from "notice"

// A form that could not be sent keeps its text where it was written, and its button sends it again (rule 25).
// Nothing is kept outside the page: closing it with the text still unsent is warned about, not saved elsewhere.

const FAILED = "No se pudo guardar. Tu texto sigue aquí."
const NOT_DONE = "No se pudo hacer: no hay conexión o el servidor falló. Inténtalo de nuevo."
const LEAVING = "Tienes texto sin guardar. Reinténtalo o bórralo, y sigue."
const TEXT = "textarea, input[type=text]"

// A button alone has no text to keep, so it only says what happened.
export function failSave(form) {
  if (!form.querySelector(TEXT)) return sayProblem(NOT_DONE)

  form.dataset.failed = ""
  const button = form.lastSubmitter ?? form.querySelector("[type=submit]")
  if (button && !button.dataset.label) {
    button.dataset.label = labelOf(button)
    setLabel(button, "Reintentar")
  }

  const said = form.querySelector(".save-failed") ?? form.appendChild(document.createElement("p"))
  said.className = "save-failed"
  said.setAttribute("role", "alert")
  said.textContent = FAILED
}

// The text that was not sent, if any is still written.
export function unsentText() {
  return [...document.querySelectorAll("form[data-failed]")]
    .some((form) => [...form.querySelectorAll(TEXT)].some((field) => field.value.trim()))
}

export function stopLeaving() {
  sayProblem(LEAVING)
}

function labelOf(button) {
  return button.tagName === "INPUT" ? button.value : button.textContent
}

function setLabel(button, text) {
  if (button.tagName === "INPUT") button.value = text
  else button.textContent = text
}

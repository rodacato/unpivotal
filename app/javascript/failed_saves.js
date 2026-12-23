import { sayProblem } from "notice"
import { textFor } from "texts"

// A form that could not be sent keeps its text where it was written, and its button sends it again (rule 25).
// Nothing is kept outside the page: leaving it with that text still unsent asks first.

const TEXT = "textarea, input[type=text]"

// A button alone has no text to keep, so it only says what happened.
export function failSave(form) {
  if (!form.querySelector(TEXT)) return sayProblem(textFor("not_done"))

  form.dataset.failed = ""
  const button = form.lastSubmitter ?? form.querySelector("[type=submit]")
  if (button && !button.dataset.label) {
    button.dataset.label = labelOf(button)
    setLabel(button, textFor("retry"))
  }

  const said = form.querySelector(".save-failed") ?? form.appendChild(document.createElement("p"))
  said.className = "save-failed"
  said.setAttribute("role", "alert")
  said.textContent = textFor("failed_save")
}

// Sending it again starts clean, so an answer that works is never taken for one more failure.
export function retrying(form) {
  if (!("failed" in form.dataset)) return

  delete form.dataset.failed
  form.querySelector(".save-failed")?.remove()
  const button = form.querySelector("[data-label]")
  if (button) {
    setLabel(button, button.dataset.label)
    delete button.dataset.label
  }
}

// Only what was written and not sent counts: a field that still holds what the page brought is not lost.
export function unsentText() {
  return [...document.querySelectorAll("form[data-failed]")]
    .some((form) => [...form.querySelectorAll(TEXT)].some((field) => field.value.trim() && field.value !== field.defaultValue))
}

export function leaveAnyway() {
  return window.confirm(textFor("leaving"))
}

function labelOf(button) {
  return button.tagName === "INPUT" ? button.value : button.textContent
}

function setLabel(button, text) {
  if (button.tagName === "INPUT") button.value = text
  else button.textContent = text
}

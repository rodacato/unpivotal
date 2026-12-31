import { sayProblem } from "notice"
import { textFor } from "texts"

// A form that could not be sent keeps its text where it was written, and its button sends it again (rule 25).
// Nothing is kept outside the page: leaving it with that text still unsent asks first.

const TEXT = "textarea, input[type=text]"

// Turbo marks the form that it is sending.
export const SAVING = "form[data-asks-first][aria-busy=true]"

// A button alone has no text to keep, so it only says what happened.
export function failSave(form) {
  if (!form.querySelector(TEXT)) return sayProblem(textFor("not_done"))

  form.dataset.failed = ""
  form.inert = false // what is said inside it would not be announced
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
  return [...document.querySelectorAll("form[data-failed]:not([data-asks-first])")]
    .some((form) => [...form.querySelectorAll(TEXT)].some((field) => field.value.trim() && field.value !== field.defaultValue))
}

// A form of settings is saved whole and with its button, so any field that was changed is lost if the page goes, not only a
// text. data-refused says that what it shows came back without being saved.
function changedSettings() {
  return [...document.querySelectorAll("form[data-asks-first]")]
    .some((form) => "refused" in form.dataset || [...form.elements].some(changed))
}

function changed(field) {
  if (field.type === "hidden") return false
  if (field.type === "file") return field.files.length > 0
  if (field.matches("[type=checkbox], [type=radio]")) return field.checked !== field.defaultChecked
  if (field.matches("select")) return [...field.options].some((option) => option.selected !== option.defaultSelected)

  return field.matches("input, textarea") && field.value !== field.defaultValue
}

// What the settings held when they were sent, or when the owner chose to lose them. What is changed after that asks again.
let settled = null

export function settle() { settled = held() }

export function unsettle() { settled = null }

// Leaving while they are being saved cancels the save, so nothing is settled until it ends.
export function unsavedSettings() {
  return changedSettings() && (document.querySelector(SAVING) !== null || held() !== settled)
}

// An answer that refuses the settings draws them as they were sent, so nothing is changed in them meanwhile. That takes the focus
// away, so the shortcuts of the page wait too, and it comes back unless the owner went elsewhere.
let focused = null

export function lockSettings(form) {
  focused = form.contains(document.activeElement) ? document.activeElement : null
  form.inert = true
}

export function unlockSettings(form) {
  form.inert = false
  if (document.activeElement === document.body) focused?.focus({ preventScroll: true })
}

function held() {
  const fields = [...document.querySelectorAll("form[data-asks-first]")].flatMap((form) => [...new FormData(form)])
  return JSON.stringify(fields.map(([name, value]) => [name, value.name ?? value, value.size]))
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

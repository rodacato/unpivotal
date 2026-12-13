import "@hotwired/turbo-rails"
import "controllers"
import { saveEverything } from "saving"

// A refresh changes the page in place. It never replaces a text that someone may be writing.
document.addEventListener("turbo:before-morph-element", (event) => {
  if (event.detail.newElement && event.target.matches("[data-keeps-draft]")) event.preventDefault()
})

// Nor does it close a correction that is open.
document.addEventListener("turbo:before-morph-attribute", (event) => {
  if (event.target.matches("details") && event.detail.attributeName === "open") event.preventDefault()
})

// The button of a step becomes the next step in the same place, so the second click of a double click is ignored.
document.addEventListener("click", (event) => {
  if (event.detail > 1 && event.target.closest(".step")) event.preventDefault()
}, true)

// A text saves before the page asks for anything else. If it cannot be saved, the page stays.
document.addEventListener("turbo:before-fetch-request", async (event) => {
  const saving = saveEverything()
  if (!saving) return

  event.preventDefault()
  if (await saving) event.detail.resume()
})

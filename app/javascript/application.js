import "@hotwired/turbo-rails"
import "controllers"
import { saveEverything } from "saving"

// A refresh changes the page in place. It never replaces a text that someone may be writing.
document.addEventListener("turbo:before-morph-element", (event) => {
  if (event.detail.newElement && event.target.matches("[data-keeps-draft]")) event.preventDefault()
})

// A text saves before the page asks for anything else. If it cannot be saved, the page stays.
document.addEventListener("turbo:before-fetch-request", async (event) => {
  const saving = saveEverything()
  if (!saving) return

  event.preventDefault()
  if (await saving) event.detail.resume()
})

import { Controller } from "@hotwired/stimulus"

// Current keeps its scroll when the page is drawn again, so the accepted stories that Done leads to could open out of
// view. It waits for the page of the link, and does so on every click, also when the address is the same.
export default class extends Controller {
  show() {
    document.addEventListener("turbo:load", () => {
      if (!new URLSearchParams(location.search).has("accepted_shown")) return

      document.getElementById("accepted-this-week")?.scrollIntoView({ block: "nearest", inline: "nearest" })
    }, { once: true })
  }
}

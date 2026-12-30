import { Controller } from "@hotwired/stimulus"

// Current keeps its scroll when the page is drawn again, so the accepted stories that Done leads to could open out of
// view. It waits for the page of the link, and does so on every click, also when the address is the same.
export default class extends Controller {
  show() {
    const waiting = new AbortController()
    document.addEventListener("unpivotal:visit-ended", () => waiting.abort(), { signal: waiting.signal })
    document.addEventListener("turbo:load", () => {
      waiting.abort()
      if (!new URLSearchParams(location.search).has("accepted_shown")) return

      document.getElementById("accepted-this-week")?.scrollIntoView({ block: "nearest", inline: "nearest" })
    }, { signal: waiting.signal })
  }
}

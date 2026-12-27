// Answers a click before the server does: the row of the story that is about to change has another tone until it is drawn
// again. The mark is not aria-busy, which holds the refresh of the board: one left behind by mistake would stop it.

let followed = null

document.addEventListener("turbo:click", (event) => { followed = event.target })

// A visit starts only once nothing stopped the click, so a link that asks about a draft first marks nothing.
document.addEventListener("turbo:visit", () => {
  if (followed) mark([rowOf(followed, followed.dataset.closesStory)])
  followed = null
})

document.addEventListener("turbo:submit-start", (event) => {
  const stories = event.target.dataset.changesStory?.split(",") ?? [undefined]
  mark(stories.map((story) => rowOf(event.target, story)))
})

// A form that another visit cut off ends without saying whether it worked, and the mark is already the one of that visit.
document.addEventListener("turbo:submit-end", (event) => { if (event.detail.success === false) unmark() })
for (const name of ["turbo:render", "turbo:before-cache", "turbo:fetch-request-error"]) document.addEventListener(name, unmark)

// It does not bubble, so it is heard on its way down.
document.addEventListener("unpivotal:stopped", unmark, true)

// The window hears it after the document, once whoever refuses an answer has refused it.
window.addEventListener("turbo:before-fetch-response", (event) => { if (event.defaultPrevented) unmark() })

// The row that was clicked, or the one over the open story. What is in neither, as a drag or a selection, names its story.
function rowOf(element, story) {
  const id = story ?? element.closest(".story")?.id.replace("open-", "")
  return element.closest(".row") ?? document.getElementById(`story-${id}`)
}

function mark(rows) {
  unmark()
  rows.forEach((row) => row?.setAttribute("data-pending", ""))
}

function unmark() {
  document.querySelectorAll("[data-pending]").forEach((row) => row.removeAttribute("data-pending"))
}

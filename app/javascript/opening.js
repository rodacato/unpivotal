import { animate } from "motion"

// What a story shows when the owner opens it appears softly. Only its opacity changes: its controls are in their place
// from the first moment. It is no animation of the stylesheet, which would run again each time the board is drawn.

let opening = null

document.addEventListener("turbo:click", ({ target }) => {
  opening = target.matches(".row-title[aria-expanded=false]") ? target.closest(".row").id.replace("story-", "open-") : null
})

document.addEventListener("turbo:morph", () => {
  if (opening) animate(document.getElementById(opening), [{ opacity: 0 }, { opacity: 1 }], { duration: 120, easing: "ease-out" })
  opening = null
})
document.addEventListener("unpivotal:visit-ended", () => { opening = null })

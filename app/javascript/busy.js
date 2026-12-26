// Whether the owner is in the middle of something on the board. A refresh that nobody asked for waits until it is over.

const FIELDS = "input:not([type=hidden], [type=checkbox], [type=radio], [type=submit], [type=button], [type=file]), textarea"
const HELD = "[data-taken], .landing, [aria-modal=true], dialog[open], :popover-open, details.menu[open], details.selection-more[open], [aria-busy=true]"

// A story in the hand, a question or a menu that is open, or a form on its way: drawing the board now would take it away.
export function holding() {
  return "dragging" in document.documentElement.dataset || document.querySelector(HELD) !== null || atA("select")
}

// What is written and not saved, also in a form that is folded or in a panel out of view.
export function writtenFields(within = ".board, .search") {
  return [...document.querySelectorAll(`:is(${within}) :is(input, textarea)`)].filter((field) => field.matches(FIELDS) && field.value !== field.defaultValue)
}

// A pause while writing is still writing: a text that was just saved can come back drawn another way, without its field.
// A cursor left in a window that the owner is not using stops nothing.
function atA(field) {
  return document.hasFocus() && document.activeElement.matches(`:is(.board, .search) :is(${field})`)
}

export function busy() {
  return holding() || atA(FIELDS) || writtenFields().length > 0 || document.querySelector(".row-check:checked") !== null
}

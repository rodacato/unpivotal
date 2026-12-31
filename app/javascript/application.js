import "@hotwired/turbo-rails"
import "controllers"
import "opening"
import "pending"
import { saveEverything } from "saving"
import { sayProblem } from "notice"
import { textFor } from "texts"
import { stopForDraft, stopForWriting, rememberSent } from "drafts"
import { failSave, retrying, unsentText, unsavedSettings, settle, unsettle, lockSettings, leaveAnyway, SAVING } from "failed_saves"
import { focusAfterVisit } from "keyboard"
import { visitOf, endVisit } from "visits"

// A cursor left in a window that the owner is not using writes nothing.
const beingWritten = (field) => field === document.activeElement && document.hasFocus()

// A refresh changes the page in place. It never replaces a text that someone may be writing.
document.addEventListener("turbo:before-morph-element", (event) => {
  const { target, detail } = event
  if (!detail.newElement || !target.matches("[data-keeps-draft]")) return

  const untouched = target.matches("[data-controller~=autosave]") && !beingWritten(target) && target.value === target.defaultValue
  if (!untouched) event.preventDefault()
})

// Nor does it close a correction that is open.
document.addEventListener("turbo:before-morph-attribute", (event) => {
  if (event.target.matches("details") && event.detail.attributeName === "open") event.preventDefault()
})

// A ⋯ menu closes once it is used or the click lands elsewhere. A refresh would keep it open, as it keeps a correction.
document.addEventListener("click", (event) => {
  document.querySelectorAll("details.menu[open]").forEach((menu) => { if (!menu.contains(event.target)) menu.open = false })
})
document.addEventListener("submit", (event) => {
  const menu = event.target.closest("details.menu")
  if (menu) menu.open = false
})

// So does a list in a popover once one of its links is chosen, as the list of panels that stays on the same page.
document.addEventListener("click", (event) => {
  const popover = event.target.closest?.("[popover]:popover-open")
  if (!popover || !event.target.closest("a")) return

  popover.hidePopover()
  if (popover.id === "panel-menu" && !event.defaultPrevented) backToPanelSwitch = true
})

// The new page has no element that had the focus, so a panel chosen from the list gives it to the title of that panel.
let backToPanelSwitch = false
const focusPanelSwitch = () => {
  if (!backToPanelSwitch) return

  backToPanelSwitch = false
  Array.from(document.querySelectorAll(".panel-switch")).find((button) => button.checkVisibility())?.focus()
}
document.addEventListener("turbo:load", focusPanelSwitch)
document.addEventListener("turbo:morph", focusPanelSwitch)
document.addEventListener("unpivotal:visit-ended", () => { backToPanelSwitch = false })

// The button of a step becomes the next step in the same place, so the second click of a double click is ignored.
document.addEventListener("click", (event) => {
  if (event.detail > 1 && event.target.closest(".step")) event.preventDefault()
}, true)

// A row opens with a click anywhere on it but on what does something else, or beside it: a near miss opens nothing.
const NOT_OPENING = "a, button, input, select, textarea, label, summary, .row-actions, .row-end, .row-select, [aria-modal]"
document.addEventListener("click", (event) => {
  const title = event.target.closest?.(".row")?.querySelector(".row-title[aria-expanded]")
  if (!title || event.target.closest(NOT_OPENING) || selectingIn(event.target.closest(".row"))) return

  title.click()
})

// Letting go after selecting the words of a row is no click on it. Words selected elsewhere do not count.
function selectingIn(row) {
  const selection = getSelection()
  return !selection.isCollapsed && selection.containsNode(row, true)
}

// A text saves before the page asks for anything else. If it cannot be saved, the page stays, and who asked is told. A visit
// left open would keep the board from refreshing. One that another click replaced meanwhile has nobody left to tell.
document.addEventListener("turbo:before-fetch-request", async (event) => {
  const saving = saveEverything()
  if (!saving) return

  event.preventDefault()
  const visit = visitOf(event)
  if (await saving) return event.detail.resume()
  if (visit && visit !== visitOf(event)) return

  if (visit) endVisit()
  event.target.dispatchEvent(new CustomEvent("unpivotal:stopped"))
})

// A selection changes several stories, so it names them all, separated by commas.
document.addEventListener("submit", (event) => {
  const { changesStory } = event.target.dataset
  if (changesStory && changesStory.split(",").some(stopForDraft)) event.preventDefault()
}, true)

// Closing a story takes what is being written in it off the page too, whether by its Cerrar or by a key.
document.addEventListener("click", (event) => {
  const story = event.target.closest?.("[data-closes-story]")?.dataset.closesStory
  if (!story) return
  if (!stopForWriting(document.getElementById(`open-${story}`))) return focusAfterVisit(() => document.getElementById(`story-${story}`))

  event.preventDefault()
  focusAfterVisit(null)
}, true)

// So does closing a panel, or hiding the accepted ones. data-hides says what leaves the page.
document.addEventListener("click", (event) => {
  const hides = event.target.closest?.("[data-hides]")?.dataset.hides
  if (!hides) return

  if ([...document.querySelectorAll(hides)].some((each) => stopForWriting(each))) event.preventDefault()
}, true)

// One story is added at a time, so adding in another panel takes the form of this one away. A panel that the project keeps
// closed is in view only while the address adds in it or focuses it. The form's own Cancelar discards only that form.
document.addEventListener("click", (event) => {
  const link = event.target.closest?.("a[href*='adding='], a[href*='focus='], .add a")
  if (!link || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return

  const next = new URL(link.href).searchParams
  const staying = [`add-${next.get("adding")}`, `panel-${next.get("adding")}`, `panel-${next.get("focus")}`]
  const leaving = [...document.querySelectorAll(".add, .panel[data-passing]")].filter((each) => !staying.includes(each.id))
  if (leaving.some((each) => stopForWriting(each, link.closest(".add")))) event.preventDefault()
}, true)

// One epic is open or edited at a time, and one story asks for the reason of its reject. A link that opens another one takes the
// form of this one away. Its own Cancelar discards only that form.
const ONE_AT_A_TIME = { epic: ".epic-form, .epic-add", rejecting: ".reject" }
document.addEventListener("click", (event) => {
  const link = event.target.closest?.("a[data-turbo-action=replace]")
  if (!link || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return

  const here = new URL(location.href), next = new URL(link.href)
  if (next.pathname !== here.pathname) return

  const leaving = Object.entries(ONE_AT_A_TIME)
    .filter(([name]) => next.searchParams.get(name) !== here.searchParams.get(name))
    .flatMap(([, forms]) => [...document.querySelectorAll(forms)])
  if (leaving.some((form) => stopForWriting(form, link.closest(".epic-form, .reject")))) event.preventDefault()
}, true)

// The button that sent a form, so a failed one can offer to send it again from the same button. While a form is
// being sent, the page it answers with is the one asked for, so it is never stopped as leaving.
let sending = 0

// The search of the project menu sends nothing that was written, so leaving while it runs still asks.
const counts = (event) => event.detail.formSubmission.formElement.id !== "finder"

// Its button goes to the page with all that was found, and that one does leave.
const onlyLooks = (form, submitter) => form.id === "finder" && submitter?.dataset.turboFrame !== "_top"
const looks = ({ detail: { formSubmission } }) => onlyLooks(formSubmission.formElement, formSubmission.submitter)

document.addEventListener("turbo:submit-start", (event) => {
  event.target.lastSubmitter = event.detail.formSubmission.submitter
  retrying(event.target)
  rememberSent(event.target)
  if (counts(event)) sending += 1
  if (!looks(event)) settle()
  if (event.target.matches("[data-asks-first]")) lockSettings(event.target, true)
})

document.addEventListener("turbo:submit-end", (event) => {
  if (counts(event)) sending = Math.max(0, sending - 1)
  if (event.target.matches("[data-asks-first]")) lockSettings(event.target, false)
  // A form that a visit or another form cut off has no success at all, and what was settled is already about that one.
  if (!looks(event) && event.detail.success === false) unsettle()
})

// Turbo ends the sending before it visits the page of the answer, and that visit must not ask again. Once it is drawn, or
// when it never comes, what is on the page asks as before.
document.addEventListener("turbo:render", unsettle)
document.addEventListener("unpivotal:visit-ended", unsettle)
window.addEventListener("turbo:before-fetch-response", (event) => {
  if (event.defaultPrevented && !onlyLooks(event.target, event.target.lastSubmitter)) unsettle()
})

// The part of the settings that keeps the focus while they are saved can still be clicked, and read only stops no checkbox.
document.addEventListener("click", (event) => { if (event.target.closest?.(SAVING)) event.preventDefault() }, true)

// Without a connection a form is not sent; when the server fails, its page would replace the text. Both keep it.
document.addEventListener("turbo:fetch-request-error", (event) => {
  const form = event.target.closest?.("form")
  if (form) failSave(form)
})

document.addEventListener("turbo:before-fetch-response", (event) => {
  const form = event.target.closest?.("form")
  if (!form || event.detail.fetchResponse.response.status < 500) return

  event.preventDefault()
  failSave(form)
})

// A link that got no answer, or a failure of the server, leaves the page as it was, with what is being written in it.
document.addEventListener("turbo:fetch-request-error", stayHere)
document.addEventListener("turbo:before-fetch-response", (event) => {
  if (event.detail.fetchResponse.response.status >= 500) stayHere(event)
})

function stayHere(event) {
  if (!visitOf(event)) return

  event.preventDefault()
  endVisit()
  sayProblem(textFor("not_done"))
}

// A text that was not sent is never left behind without asking, whether the browser closes or a link goes elsewhere.
// Back and Forward are the exception: Turbo restores those pages without an event that can stop them.
window.addEventListener("beforeunload", (event) => {
  if (unsentText() || unsavedSettings()) event.preventDefault()
})

document.addEventListener("turbo:before-visit", (event) => {
  if (!(sending === 0 && unsentText()) && !unsavedSettings()) return
  if (leaveAnyway()) return settle()

  event.preventDefault()
  if (sending === 0) unsettle()
})

// Any other form on the page of some settings draws that page again, or leaves it, as restoring a story or pausing the project
// do. One that closes a dialog leaves nothing.
document.addEventListener("submit", (event) => {
  const { target, submitter } = event
  if (target.matches("[data-asks-first]") || target.method === "dialog" || onlyLooks(target, submitter)) return

  if (unsavedSettings() && !leaveAnyway()) event.preventDefault()
}, true)

// Cancelar is already the answer. Turbo says this only for a link that it follows here, and not in another tab.
document.addEventListener("turbo:click", ({ target }) => { if (target.matches("[data-discards]")) settle() })

// What is too large never reaches a page that could explain it. What was written stays.
document.addEventListener("turbo:before-fetch-response", (event) => {
  const { response } = event.detail.fetchResponse
  if (response.status !== 413) return

  event.preventDefault()
  sayProblem(textFor("too_large"))
})

// When the session ended, the answer to a form is the login page. Drawing it would lose what was written.
document.addEventListener("turbo:before-fetch-response", (event) => {
  const { response } = event.detail.fetchResponse
  const form = event.target.closest("form:not([data-ends-session])")
  if (!form || !response.redirected || new URL(response.url).pathname !== document.body.dataset.loginPath) return

  event.preventDefault()
  sayProblem(textFor("session_ended"))
})

import { Controller } from "@hotwired/stimulus"
import { busy, holding, writtenFields } from "busy"
import { goBackTo } from "drafts"
import { unsentText } from "failed_saves"
import { saveEverything } from "saving"
import { textFor } from "texts"

const TICK = 1000
const REST = 5000 // the least between two requests when the owner comes and goes
const RETRY = 10000
const LONGEST = 15000

const TOKENS = /<input type="hidden" name="authenticity_token"[^>]*>|<meta name="cs(rf-token|p-nonce)"[^>]*>| nonce="[^"]*"/g

// Asks for the board again while its window is in view, and draws it only when nothing would be interrupted. It asks and
// draws on its own, not with a visit of Turbo: a visit saves texts, may ask a question, draws a login or an error in place
// of the board, and leaves a moment between looking whether the owner is free and drawing.
export default class extends Controller {
  static targets = ["text", "button"]
  static values = { every: Number }

  connect() {
    this.changes = this.typed = 0
    this.drawn()
    this.clock = setInterval(() => this.tick(), TICK)
    this.listening = new AbortController()
    const on = (target, names, act) => names.forEach((name) => target.addEventListener(name, act, { capture: true, signal: this.listening.signal }))
    on(document, ["visibilitychange"], () => this.back())
    on(window, ["focus"], (event) => { if (event.target === window) this.back() })
    on(document, ["turbo:load", "turbo:morph"], () => this.drawn())
    on(document, ["autosave:saved"], () => this.savedAlone())
    on(document, ["turbo:visit", "turbo:submit-start"], () => { this.changes += 1 })
    on(document, ["input"], () => { this.typed += 1 })
    on(window, ["pointerdown"], (event) => { this.pressing = event.button === 0 })
    on(window, ["pointerup", "pointercancel", "blur"], (event) => { if (event.type !== "blur" || event.target === window) this.pressing = false })
  }

  disconnect() {
    this.changes += 1
    clearInterval(this.clock)
    this.listening.abort()
  }

  // The page is the server's again, whoever asked for it.
  drawn() {
    this.changes += 1
    this.since = new Date()
    this.last = Date.now()
    this.next = this.last + this.everyValue * 1000
    this.seen = summary(document)
    this.html = null
    this.waiting = false
    this.problem = null
    this.show()
  }

  // After a text of the owner saved on its own, the page differs because of it, and that is no news.
  savedAlone() {
    this.changes += 1
    if (!this.waiting) this.seen = null
  }

  back() {
    if (document.hidden) return

    this.next = Math.min(this.next, this.last + REST)
    this.tick()
  }

  tick() {
    this.show()
    if (document.hidden || this.asking) return
    if (Date.now() >= this.next || (this.waiting && !this.busy)) this.refresh()
  }

  // Asked for with the button, it draws also over a text or a selection, which a refresh keeps, but never takes a text away.
  async now() {
    if (holding() || unsentText()) return
    if ((await saveEverything()) === false) return

    if (this.asking) this.askAgain = true
    else this.refresh({ asked: true })
  }

  async refresh({ asked = false } = {}) {
    const free = asked || !this.busy
    const { changes, typed } = this
    this.asking = true
    this.last = Date.now()
    this.next = this.last + this.everyValue * 1000
    try {
      const html = await this.ask()
      // An answer from before something that the owner did is already old.
      if (changes !== this.changes) return this.soon()
      if (withoutTokens(html) === this.html) return this.upToDate()

      const page = new DOMParser().parseFromString(html, "text/html")
      if (free && typed === this.typed && (asked ? !holding() : !this.busy)) return this.draw(page, html)

      this.seen ??= summary(page)
      this.waiting = summary(page) !== this.seen
    } catch {
      this.waiting = false
      this.problem ??= "stale"
      this.next = Date.now() + Math.min(RETRY, this.everyValue * 1000)
    } finally {
      this.asking = false
      if (this.element.isConnected) this.show()
      if (this.askAgain && this.element.isConnected) this.refresh({ asked: true })
      this.askAgain = false
    }
  }

  soon() {
    this.next = Math.min(this.next, Date.now() + REST)
  }

  upToDate() {
    this.waiting = false
    this.since = new Date()
  }

  async ask() {
    const response = await fetch(location.href, {
      headers: { Accept: "text/html", "X-Auto-Refresh": "true", "X-Search": encodeURIComponent(searched()) }, cache: "no-store", signal: AbortSignal.timeout(LONGEST)
    })
    this.problem = null
    if (response.redirected && new URL(response.url).pathname === document.body.dataset.loginPath) this.problem = "stale_session"
    if (!response.ok || response.redirected) throw new Error("not the board")

    return response.text()
  }

  draw(page, html) {
    const written = writtenFields()
    const lost = written.find((field) => !page.getElementById(field.id))
    if (lost) {
      this.waiting = true
      return goBackTo(lost)
    }
    // After a deploy the page needs its new scripts and styles, once nothing is written.
    const outdated = assets(page) !== assets(document)
    if (outdated && written.length === 0) return location.reload()

    // The notice of the last action stays until the owner closes it, with its Deshacer.
    page.getElementById("notice").replaceWith(document.importNode(document.getElementById("notice"), true))
    document.title = page.title
    keepShifted(page)
    keeping(writtenFields("body"), () => window.Turbo.morphBodyElements(document.body, page.body))
    this.html = outdated ? null : withoutTokens(html)
  }

  get busy() {
    return this.pressing || busy()
  }

  // Says nothing while all is well. A change that is about to be drawn is not announced either.
  show() {
    const waiting = this.waiting && this.busy
    const text = this.problem ? textFor(this.problem, { time: clockTime(this.since) }) : waiting ? textFor("changes_waiting") : ""
    if (this.textTarget.textContent !== text) this.textTarget.textContent = text
    this.element.hidden = text === ""
    this.buttonTarget.textContent = textFor(this.problem ? "retry" : "see_now")
    this.buttonTarget.hidden = this.problem === "stale_session" || holding() || unsentText()
  }
}

// Every answer brings new tokens, although nothing else changed.
function withoutTokens(html) {
  return html.replace(TOKENS, "")
}

// What the owner would see change on the board. What only this window says does not count.
function summary(page) {
  const board = page.querySelector(".board").cloneNode(true)
  board.querySelectorAll(".saved, .save-failed, .row-shifted, .landing").forEach((each) => each.remove())
  return board.textContent.replace(/\s+/g, " ")
}

// Every tab searches in the same session, so the page is asked for the search that this one shows.
function searched() {
  return document.getElementById("panel-search")?.dataset.revealOfValue ?? ""
}

// The stories that the last action took to another week stay marked for as long as its notice stays.
function keepShifted(page) {
  if (!document.querySelector("#notice .notice")) return

  document.querySelectorAll(".row-shifted").forEach((mark) => {
    const facts = page.getElementById(mark.closest(".row").id)?.querySelector(".row-facts")
    facts?.insertBefore(page.importNode(mark, true), facts.children[[...mark.parentElement.children].indexOf(mark)] ?? null)
  })
}

// Most fields say on their own that they keep a draft. The others keep it here too.
function keeping(fields, draw) {
  const keep = (event) => { if (fields.includes(event.target)) event.preventDefault() }
  document.addEventListener("turbo:before-morph-element", keep)
  draw()
  document.removeEventListener("turbo:before-morph-element", keep)
}

function assets(page) {
  return [...page.querySelectorAll("head [data-turbo-track=reload]")].map((each) => each.getAttribute("href") ?? each.textContent).join("\n")
}

function clockTime(time) {
  return [time.getHours(), time.getMinutes()].map((each) => String(each).padStart(2, "0")).join(":")
}

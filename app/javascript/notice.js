import { textFor } from "texts"

// Says a problem that only the browser knows, in the place where the server says its own.
export function sayProblem(text) {
  document.getElementById("notice").replaceChildren(notice(text, { className: "notice notice-problem", role: "alert" }))
}

// Says something done in the browser alone, such as a copy. It goes beside the server's notice, whose Deshacer stays.
export function sayDone(text) {
  const place = document.getElementById("notice")
  place.querySelectorAll("[data-said]").forEach((said) => said.remove())
  const done = notice(text, { className: "notice", role: "status" })
  done.dataset.said = ""
  place.append(done)
}

function notice(text, { className, role }) {
  const notice = document.createElement("div")
  notice.className = className
  notice.setAttribute("role", role)
  notice.dataset.controller = "notice"
  notice.dataset.turboTemporary = ""
  const close = document.createElement("button")
  close.type = "button"
  close.dataset.action = "notice#close"
  close.setAttribute("aria-label", textFor("close_notice"))
  close.textContent = "×"
  const message = document.createElement("span")
  message.textContent = text
  notice.append(message, close)
  return notice
}

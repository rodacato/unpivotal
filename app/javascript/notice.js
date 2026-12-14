// Says a problem that only the browser knows, in the place where the server says its own.
export function sayProblem(text) {
  const notice = document.createElement("div")
  notice.className = "notice notice-problem"
  notice.setAttribute("role", "alert")
  notice.dataset.controller = "notice"
  notice.dataset.turboTemporary = ""
  const close = document.createElement("button")
  close.type = "button"
  close.dataset.action = "notice#close"
  close.setAttribute("aria-label", "Cerrar aviso")
  close.textContent = "×"
  const message = document.createElement("span")
  message.textContent = text
  notice.append(message, close)
  document.getElementById("notice").replaceChildren(notice)
}

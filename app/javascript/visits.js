// Turbo answers a visit that got no answer by sending the browser there, which draws its own error over what was being
// written. Until the answer is drawn neither the page nor its address changed, so ending the visit leaves both as they were.

// The page that a visit asks for. Back and Forward changed the address already, so those go on as Turbo does them. A page
// without a place for a notice has nothing written that could be kept.
export function visitOf(event) {
  if (event.target !== document.documentElement || !document.getElementById("notice")) return null

  const visit = window.Turbo.session.navigator.currentVisit
  return visit?.action === "restore" ? null : visit
}

// Turbo ends a visit only by announcing a page that was loaded, and the board would take that for being up to date. What
// was waiting for the page of this visit is told, so it does not act on a later one.
export function endVisit() {
  const { navigator, adapter } = window.Turbo.session
  adapter.visitFailed(navigator.currentVisit)
  navigator.stop()
  document.documentElement.removeAttribute("aria-busy")
  document.dispatchEvent(new CustomEvent("unpivotal:visit-ended"))
}

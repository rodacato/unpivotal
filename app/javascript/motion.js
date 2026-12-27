// Every animation of the app goes through here, so none runs for whoever asked their system for less motion.
export function animate(element, frames, options) {
  if (!matchMedia("(prefers-reduced-motion: reduce)").matches) element?.animate(frames, options)
}

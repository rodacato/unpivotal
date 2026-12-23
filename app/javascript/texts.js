// The texts that scripts show, which the layout renders in the language of the page.
// A %{name} in one is replaced with values[name].
export function textFor(name, values = {}) {
  const texts = JSON.parse(document.getElementById("texts").textContent)
  return texts[name].replace(/%\{(\w+)\}/g, (_, key) => values[key])
}

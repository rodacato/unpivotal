// The texts on the page that save on their own.
const fields = new Set()

export const watch = (field) => fields.add(field)
export const forget = (field) => fields.delete(field)

// Returns nothing when all is saved, or a promise that says whether it could be.
export function saveEverything() {
  const unsaved = [...fields].filter((field) => field.unsaved)
  if (unsaved.length === 0) return

  return Promise.all(unsaved.map((field) => field.save())).then(() => unsaved.every((field) => !field.unsaved))
}

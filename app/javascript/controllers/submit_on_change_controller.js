import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  submit(event) {
    if (yearBeingTyped(event?.target)) return

    this.element.requestSubmit()
  }
}

// A date typed on the keyboard changes after each digit of its year: 0002, 0020, 0202. Only a whole year is sent.
function yearBeingTyped(field) {
  return field?.type === "date" && field.value !== "" && Number(field.value.slice(0, 4)) < 1000
}

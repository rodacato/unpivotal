import { Controller } from "@hotwired/stimulus"
import { sayProblem } from "notice"
import { textFor } from "texts"

// One request takes up to 11 MB, so images that weigh more together are refused here, before they travel.
const LARGEST = 10 * 1024 * 1024

// Sends the images dropped on the box, pasted anywhere on the page or chosen with the picker, all through the same form.
export default class extends Controller {
  static targets = ["input"]

  over(event) {
    if (!hasFiles(event.dataTransfer)) return

    event.preventDefault()
    this.element.dataset.over = ""
  }

  leave() {
    delete this.element.dataset.over
  }

  drop(event) {
    if (!hasFiles(event.dataTransfer)) return

    event.preventDefault()
    this.leave()
    this.sendFiles(event.dataTransfer.files)
  }

  // Text pasted stays text, also when a spreadsheet sends a picture of it beside the text; only a file alone becomes an image.
  paste(event) {
    const clipboard = event.clipboardData
    const files = clipboard?.files
    if (!files || files.length === 0) return
    if (Array.from(clipboard.types).some((type) => type.startsWith("text/"))) return

    event.preventDefault()
    this.sendFiles(files)
  }

  send() {
    const files = Array.from(this.inputTarget.files)
    if (files.length === 0) return
    if (files.reduce((total, file) => total + file.size, 0) > LARGEST) {
      this.inputTarget.value = ""
      return sayProblem(textFor("image_too_big"))
    }

    this.element.requestSubmit()
  }

  // Choosing the same image again is a change only if the field is empty. A failed form keeps it, to send it again.
  sent(event) {
    if (event.detail.success) this.inputTarget.value = ""
  }

  sendFiles(files) {
    const chosen = new DataTransfer()
    for (const file of files) chosen.items.add(file)
    this.inputTarget.files = chosen.files
    this.send()
  }
}

function hasFiles(transfer) {
  return Array.from(transfer?.types || []).includes("Files")
}

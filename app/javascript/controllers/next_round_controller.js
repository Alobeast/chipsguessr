import { Controller } from "@hotwired/stimulus"

// Clicks and keys right after the reveal are ignored, so a double-click never skips the result.
const IGNORE_MS = 500
const NEXT_KEYS = [ "Enter", " " ]
// Elements that keep their own Enter and Space.
const OWN_KEYS_SELECTOR = "input, textarea, select, button, a, [contenteditable]"

// On the "Next round" (or "See the summary") link of a result: a click on the map
// (reported by the map controller) or Enter or Space follows the link.
export default class extends Controller {
  connect() {
    this.revealedAt = performance.now()
    this.onMapClick = () => this.next()
    this.onKeydown = (event) => this.keydown(event)
    window.addEventListener("chips:map-click", this.onMapClick)
    window.addEventListener("keydown", this.onKeydown)
  }

  disconnect() {
    window.removeEventListener("chips:map-click", this.onMapClick)
    window.removeEventListener("keydown", this.onKeydown)
  }

  keydown(event) {
    if (!NEXT_KEYS.includes(event.key) || event.repeat) return
    if (event.target.closest?.(OWN_KEYS_SELECTOR)) return

    event.preventDefault() // Space would scroll the page
    this.next()
  }

  next() {
    if (performance.now() - this.revealedAt < IGNORE_MS) return

    this.element.click()
  }
}

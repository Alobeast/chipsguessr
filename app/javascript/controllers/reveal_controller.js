import { Controller } from "@hotwired/stimulus"

// Rendered with the result of a guess: tells the map which countries to reveal.
export default class extends Controller {
  static values = { isoCodes: Array, guess: String }

  connect() {
    window.dispatchEvent(new CustomEvent("chips:reveal", {
      detail: { isoCodes: this.isoCodesValue, guess: this.guessValue }
    }))
  }
}

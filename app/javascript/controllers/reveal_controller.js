import { Controller } from "@hotwired/stimulus"

// Rendered with the result of a guess: tells the map which countries to reveal,
// and the line to draw from a wrong guess to the closest country of sale.
export default class extends Controller {
  static values = { isoCodes: Array, guess: String, line: Object }

  connect() {
    const line = this.hasLineValue ? this.lineValue : null
    window.dispatchEvent(new CustomEvent("chips:reveal", {
      detail: { isoCodes: this.isoCodesValue, guess: this.guessValue, line }
    }))
  }
}

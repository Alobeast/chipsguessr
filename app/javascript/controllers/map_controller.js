import { Controller } from "@hotwired/stimulus"
import { map as createMap, geoJSON, latLngBounds } from "leaflet"

// The guess form rendered next to the map by games/_round.
const GUESS_FORM_ID = "guess-form"

// "Sticker" countries: land with dark borders (the sea and the shadow are in the CSS).
// Strokes are in screen pixels: thin borders, so that small islands keep their shape.
const COUNTRY_STYLE = { color: "#1e1b16", weight: 1, fillColor: "#f7e7b4", fillOpacity: 1 }
const HOVERED_COUNTRY_STYLE = { fillColor: "#ffd45c" }

// The inhabited world: from 60°S, below the southern tip of every country but
// Antarctica, to the north of Greenland. The map shows it whole, and panning stops there.
const MAP_BOUNDS = latLngBounds([ -60, -180 ], [ 84, 180 ])
// Free fractional zoom, so that the map bounds fit the panel exactly;
// the zoom buttons and the wheel still step by half a level.
const ZOOM_SNAP = 0
const ZOOM_DELTA = 0.5

// After a guess: the countries of sale, the guessed country, and the whole map.
const SOLD_IN_CLASS = "sold-in"
const GUESSED_CLASS = "guessed"
const REVEALED_CLASS = "revealed"

// Shows the countries from a GeoJSON URL, without tiles. Clicking a country
// puts its code in the guess form and submits it, once (Turbo shows the result).
// Once the result reveals the answer, the map colours it and reports its clicks
// (chips:map-click), which lead to the next round.
export default class extends Controller {
  static values = { url: String }

  async connect() {
    this.map = createMap(this.element, {
      attributionControl: false,
      zoomSnap: ZOOM_SNAP,
      zoomDelta: ZOOM_DELTA,
      maxBounds: MAP_BOUNDS,
      maxBoundsViscosity: 1
    })

    const response = await fetch(this.urlValue)
    const collection = await response.json()
    if (!this.map) return // disconnected while loading

    const countries = this.countries = geoJSON(collection, {
      style: COUNTRY_STYLE,
      onEachFeature: (feature, layer) => {
        layer.on({
          mouseover: () => layer.setStyle(HOVERED_COUNTRY_STYLE),
          mouseout: () => countries.resetStyle(layer),
          click: () => this.guess(feature.properties.iso_code)
        })
      }
    }).addTo(this.map)
    // Clicks on a country bubble up to the map too.
    this.map.on("click", () => {
      if (this.revealed) window.dispatchEvent(new CustomEvent("chips:map-click"))
    })

    this.bounds = MAP_BOUNDS
    // Leaflet draws the SVG shapes only once the map has a view.
    this.showMapBounds()
    this.map.on("resize", () => this.showMapBounds())

    countries.eachLayer((layer) => {
      layer.getElement().dataset.isoCode = layer.feature.properties.iso_code
    })
  }

  disconnect() {
    this.map?.remove()
    this.map = null
  }

  guess(isoCode) {
    // One guess per page: a second click (or a double-click) would race the first.
    if (this.submitted) return
    this.submitted = true

    const form = document.getElementById(GUESS_FORM_ID)
    form.elements.guess.value = isoCode
    form.requestSubmit()
  }

  reveal({ detail: { isoCodes, guess } }) {
    this.revealed = true
    this.element.classList.add(REVEALED_CLASS)
    this.countries?.eachLayer((layer) => {
      const isoCode = layer.feature.properties.iso_code
      const element = layer.getElement()
      element.classList.toggle(SOLD_IN_CLASS, isoCodes.includes(isoCode))
      element.classList.toggle(GUESSED_CLASS, isoCode === guess)
    })
  }

  // Fits the map bounds in the panel (the sea fills the rest) and forbids zooming out beyond that view.
  showMapBounds() {
    this.map.setMinZoom(0)
    this.map.fitBounds(this.bounds, { animate: false })
    this.map.setMinZoom(this.map.getZoom())
  }
}

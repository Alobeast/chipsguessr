import { Controller } from "@hotwired/stimulus"
import { map as createMap, geoJSON, latLngBounds, polyline, circleMarker, marker, divIcon } from "leaflet"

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

// The line from a wrong guess to the closest country of sale (styled in the CSS).
// It takes no clicks: a click on the map still leads to the next round.
const LINE_STYLE = { className: "guess-line", interactive: false }
// A light casing under the dashed line, so that it stands out on the sea too.
const LINE_CASING_STYLE = { className: "guess-line-casing", interactive: false }
const DOT_RADIUS = 6
const SALE_DOT_STYLE = { className: "guess-line-sale", radius: DOT_RADIUS, interactive: false }
const GUESS_DOT_STYLE = { className: "guess-line-guess", radius: DOT_RADIUS, interactive: false }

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

  reveal({ detail: { isoCodes, guess, line } }) {
    this.revealed = true
    this.element.classList.add(REVEALED_CLASS)
    if (line) this.drawLine(line)
    this.countries?.eachLayer((layer) => {
      const isoCode = layer.feature.properties.iso_code
      const element = layer.getElement()
      element.classList.toggle(SOLD_IN_CLASS, isoCodes.includes(isoCode))
      element.classList.toggle(GUESSED_CLASS, isoCode === guess)
    })
  }

  // Segments (two when the line crosses the antimeridian), a dot at each end, and
  // the distance in a pill, in the middle of the longest segment.
  drawLine({ segments, guess, sale, label }) {
    polyline(segments, LINE_CASING_STYLE).addTo(this.map)
    polyline(segments, LINE_STYLE).addTo(this.map)
    circleMarker(guess, GUESS_DOT_STYLE).addTo(this.map)
    circleMarker(sale, SALE_DOT_STYLE).addTo(this.map)

    const longest = segments.reduce((a, b) => (this.length(b) > this.length(a) ? b : a))
    const middle = [ (longest[0][0] + longest[1][0]) / 2, (longest[0][1] + longest[1][1]) / 2 ]
    const pill = document.createElement("span")
    pill.className = "guess-line-pill"
    pill.textContent = label
    const icon = divIcon({ className: "guess-line-label", html: pill, iconSize: null })
    marker(middle, { icon, interactive: false, keyboard: false }).addTo(this.map)
  }

  length([ [ lat1, lon1 ], [ lat2, lon2 ] ]) {
    return Math.hypot(lat2 - lat1, lon2 - lon1)
  }

  // Fits the map bounds in the panel (the sea fills the rest) and forbids zooming out beyond that view.
  showMapBounds() {
    this.map.setMinZoom(0)
    this.map.fitBounds(this.bounds, { animate: false })
    this.map.setMinZoom(this.map.getZoom())
  }
}

import { Controller } from "@hotwired/stimulus"
import { map as createMap, geoJSON } from "leaflet"

// The guess form rendered next to the map by sandbox/show.
const GUESS_FORM_ID = "guess-form"

const COUNTRY_STYLE = { color: "#5b6770", weight: 1, fillColor: "#efe9d8", fillOpacity: 1 }
const HOVERED_COUNTRY_STYLE = { fillColor: "#f2b134" }

// Shows the countries from a GeoJSON URL, without tiles. Clicking a country
// puts its code in the guess form and submits it (Turbo shows the result).
export default class extends Controller {
  static values = { url: String }

  async connect() {
    this.map = createMap(this.element, { attributionControl: false })

    const response = await fetch(this.urlValue)
    const collection = await response.json()
    if (!this.map) return // disconnected while loading

    const countries = geoJSON(collection, {
      style: COUNTRY_STYLE,
      onEachFeature: (feature, layer) => {
        layer.on({
          mouseover: () => layer.setStyle(HOVERED_COUNTRY_STYLE),
          mouseout: () => countries.resetStyle(layer),
          click: () => this.guess(feature.properties.iso_code)
        })
      }
    }).addTo(this.map)

    // Leaflet draws the SVG shapes only once the map has a view.
    this.map.fitBounds(countries.getBounds())
    countries.eachLayer((layer) => {
      layer.getElement().dataset.isoCode = layer.feature.properties.iso_code
    })
  }

  disconnect() {
    this.map?.remove()
    this.map = null
  }

  guess(isoCode) {
    const form = document.getElementById(GUESS_FORM_ID)
    form.elements.guess.value = isoCode
    form.requestSubmit()
  }
}

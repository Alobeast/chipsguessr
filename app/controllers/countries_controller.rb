class CountriesController < ApplicationController
  # Borders change only when countries are imported again.
  CACHE_DURATION = 1.day

  def index
    expires_in CACHE_DURATION, public: true
    render body: Countries::FeatureCollection.call, content_type: Mime[:geojson]
  end
end

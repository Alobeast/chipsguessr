module SandboxHelper
  METERS_PER_KM = 1000.0

  # A distance in meters, shown in whole kilometres: "111 km".
  def distance_in_km(meters)
    "#{(meters / METERS_PER_KM).round} km"
  end
end

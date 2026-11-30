namespace :countries do
  desc "Import country borders from the Natural Earth GeoJSON file"
  task import: :environment do
    path = Rails.root.join("db/data/natural_earth/ne_50m_admin_0_countries.geojson")
    report = Countries::Importer.call(path:)

    puts "Imported #{report.imported} countries."
    puts "Skipped #{report.skipped.size} territories:"
    report.skipped.each { |territory| puts "  - #{territory[:name]} (#{territory[:reason]})" }
  end
end

namespace :products do
  desc "Import chips from the Open Food Facts snapshot (run countries:import first)"
  task import: :environment do
    path = Rails.root.join("db/data/open_food_facts/chips.json")
    report = Products::Importer.call(path:)

    puts "Imported #{report.imported} products."
    puts "Skipped #{report.skipped.size} products with no known country."
    unknown = report.unknown_iso_codes.sort_by { |iso_code, count| [ -count, iso_code ] }
    puts "Unknown ISO codes: #{unknown.map { |iso_code, count| "#{iso_code} (#{count})" }.join(", ").presence || "none"}"
  end
end

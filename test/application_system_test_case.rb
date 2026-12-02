require "test_helper"
require "capybara/selenium/driver"

Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeStorageClearFix)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 900 ]

  # /countries.geojson is cached for a day, and Capybara's reset keeps the HTTP
  # cache: clear it so that each test draws its own countries.
  setup { page.driver.browser.execute_cdp("Network.clearBrowserCache") }
end

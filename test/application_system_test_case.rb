require "test_helper"
require "capybara/selenium/driver"

Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeStorageClearFix)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 900 ]
end

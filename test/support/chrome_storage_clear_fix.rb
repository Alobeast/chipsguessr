# Workaround for Capybara 3.40.0 with recent Chrome (158+).
#
# Between tests, Capybara resets the session with the CDP command
# Storage.clearDataForOrigin and the origin "*", which Chrome now rejects
# ("* is not a valid URL"): every system test then errors in its teardown.
# This sends the test server's origin instead, the only origin the tests use.
#
# Prepended to Capybara::Selenium::Driver::ChromeDriver by
# test/application_system_test_case.rb. Remove it once Capybara fixes the reset
# (see docs/backlog.md).
module ChromeStorageClearFix
  ANY_ORIGIN = "*"

  def execute_cdp(cmd, params = {})
    server = Capybara.current_session.server
    if cmd == "Storage.clearDataForOrigin" && params[:origin] == ANY_ORIGIN && server
      params = params.merge(origin: server.base_url)
    end

    super
  end
end

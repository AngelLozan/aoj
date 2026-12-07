require "test_helper"

# Chrome 158+ rejects origin "*" in the DevTools call Storage.clearDataForOrigin, which Capybara 3.40 makes on every
# session reset ("invalid argument: * is not a valid URL"), so every system test errored in CI. Clear cookies and the
# app's own origin instead. Remove once Capybara ships a fix.
module ChromeResetWithoutWildcardOrigin
  def execute_cdp(cmd, **params)
    return super unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

    super("Network.clearBrowserCookies")
    origin = Capybara.current_session.server&.base_url
    super(cmd, **params, origin: origin) if origin
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeResetWithoutWildcardOrigin)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [1400, 1400] do |options|
    # Run locally against the same Chrome as CI: CHROME_BIN=<Chrome for Testing binary> (and CHROMEDRIVER_BIN).
    options.binary = ENV["CHROME_BIN"] if ENV["CHROME_BIN"].present?
  end

  # The cookie-consent banner is fixed over the bottom of the page and, depending on the Chrome version's layout,
  # covers form buttons ("element click intercepted"). Consent once per test, the way a visitor would.
  def visit(*)
    super
    return if @cookie_consent_given

    within("[data-controller='cookies']") { click_on "Accept" } if page.has_button?("Accept", wait: 1)
    @cookie_consent_given = true
  end
end

if ENV["CHROMEDRIVER_BIN"].present?
  Selenium::WebDriver::Chrome::Service.driver_path = ENV["CHROMEDRIVER_BIN"]
end

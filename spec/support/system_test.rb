# system spec（本物のブラウザを動かすテスト）の設定（#32）
chromium = "/usr/bin/chromium"
chromium_installed = File.exist?(chromium)

# 開発用コンテナでは Dockerfile.dev で入れた Chromium を使う。Chromium がない環境では、Selenium が見つけた Chrome を使う
Selenium::WebDriver::Chrome::Service.driver_path = "/usr/bin/chromedriver" if chromium_installed

# Chrome 158 以降は、Capybara 3.40.0 がテストの後片付けで使う origin: "*" を受け付けない。代わりに Cookie をすべて消す
# （このアプリは localStorage を使っていない）。修正済みの Capybara が出たら、このモジュールは削除する
# https://github.com/teamcapybara/capybara/issues/2865
module ChromeResetWithoutWildcard
  private

  def execute_cdp(cmd, params = {})
    return super unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

    super("Network.clearBrowserCookies")
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeResetWithoutWildcard)

RSpec.configure do |config|
  config.before(:each, type: :system) do
    driven_by :selenium, using: :headless_chrome, screen_size: [ 1400, 900 ] do |options|
      options.binary = chromium if chromium_installed
      options.add_argument("--no-sandbox") # コンテナの root ユーザーでも起動できるようにする
      options.add_argument("--disable-dev-shm-usage") # コンテナの共有メモリ（64MB）不足で落ちるのを防ぐ
      # ブラウザからも外部に通信しない（サムネイルの画像など。WebMock ではブラウザの通信を止められない）
      options.add_argument("--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE 127.0.0.1")
    end
  end
end

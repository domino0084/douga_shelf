require "webmock/rspec"

# テスト中は外部への通信を止める（localhost だけ許可）
WebMock.disable_net_connect!(allow_localhost: true)

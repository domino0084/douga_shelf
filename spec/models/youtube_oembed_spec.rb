require "rails_helper"

RSpec.describe YoutubeOembed do
  let(:video_id) { "jOorxsNGCro" }
  let(:oembed_request) do
    stub_request(:get, "https://www.youtube.com/oembed").with(query: { url: "https://www.youtube.com/watch?v=#{video_id}", format: "json" })
  end

  def json_response(body)
    { status: 200, body: body.to_json, headers: { "Content-Type" => "application/json" } }
  end

  describe ".fetch" do
    context "取得できた場合" do
      it "タイトル・チャンネル名・サムネイルを返す（前後の空白は除く）" do
        oembed_request.to_return(json_response(title: " 動画のタイトル ", author_name: "チャンネル名", thumbnail_url: "https://i.ytimg.com/vi/jOorxsNGCro/hqdefault.jpg"))
        expect(described_class.fetch(video_id)).to eq(title: "動画のタイトル", channel_name: "チャンネル名", thumbnail_url: "https://i.ytimg.com/vi/jOorxsNGCro/hqdefault.jpg")
      end

      it "チャンネル名とサムネイルがなければ nil にする" do
        oembed_request.to_return(json_response(title: "動画のタイトル"))
        expect(described_class.fetch(video_id)).to eq(title: "動画のタイトル", channel_name: nil, thumbnail_url: nil)
      end

      it "接続3秒・読み込み3秒のタイムアウトを設定して問い合わせる" do
        oembed_request.to_return(json_response(title: "動画のタイトル"))
        expect(Net::HTTP).to receive(:start).with("www.youtube.com", 443, hash_including(open_timeout: 3, read_timeout: 3)).and_call_original
        described_class.fetch(video_id)
      end
    end

    context "取得できなかった場合" do
      it "存在しない動画（404）なら nil を返し、ログに警告を残す" do
        oembed_request.to_return(status: 404, body: "Not Found")
        allow(Rails.logger).to receive(:warn)
        expect(described_class.fetch(video_id)).to be_nil
        expect(Rails.logger).to have_received(:warn).with("[YoutubeOembed] #{video_id}: HTTP 404")
      end

      it "非公開の動画（401）なら nil を返す" do
        oembed_request.to_return(status: 401, body: "Unauthorized")
        expect(described_class.fetch(video_id)).to be_nil
      end

      it "タイムアウトしたら nil を返す" do
        oembed_request.to_timeout
        expect(described_class.fetch(video_id)).to be_nil
      end

      it "通信エラーなら nil を返す" do
        oembed_request.to_raise(SocketError)
        expect(described_class.fetch(video_id)).to be_nil
      end

      it "JSON が壊れていたら nil を返す" do
        oembed_request.to_return(status: 200, body: "<html>")
        expect(described_class.fetch(video_id)).to be_nil
      end

      it "タイトルが空なら nil を返す" do
        oembed_request.to_return(json_response(title: " "))
        expect(described_class.fetch(video_id)).to be_nil
      end
    end
  end
end

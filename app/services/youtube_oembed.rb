require "net/http"

# YouTube の oEmbed API から動画の情報（タイトル・チャンネル名・サムネイル）を取得する
# 取得できなかったとき（200 以外・タイムアウト・通信エラー・JSON の不備・タイトルが空）は nil を返す
class YoutubeOembed
  ENDPOINT = "https://www.youtube.com/oembed"
  OPEN_TIMEOUT = 3
  READ_TIMEOUT = 3

  def self.fetch(video_id)
    new(video_id).fetch
  end

  def initialize(video_id)
    @video_id = video_id
  end

  def fetch
    response = request
    return failure("HTTP #{response.code}") unless response.is_a?(Net::HTTPSuccess)

    data = JSON.parse(response.body)
    title = data["title"].to_s.strip
    return failure("title is blank") if title.empty?

    {
      title: title,
      channel_name: data["author_name"].to_s.strip.presence,
      thumbnail_url: data["thumbnail_url"].to_s.strip.presence
    }
  rescue StandardError => e
    failure("#{e.class}: #{e.message}")
  end

  private

  attr_reader :video_id

  def request
    uri = URI(ENDPOINT)
    uri.query = URI.encode_www_form(url: "https://www.youtube.com/watch?v=#{video_id}", format: "json")

    Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: OPEN_TIMEOUT, read_timeout: READ_TIMEOUT) do |http|
      http.get(uri.request_uri)
    end
  end

  def failure(reason)
    Rails.logger.warn("[YoutubeOembed] #{video_id}: #{reason}")
    nil
  end
end

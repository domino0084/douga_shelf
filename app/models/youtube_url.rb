# YouTube の動画 URL から動画ID（11文字）を取り出す
class YoutubeUrl
  VIDEO_ID_FORMAT = /\A[\w-]{11}\z/
  YOUTUBE_HOSTS = %w[youtube.com www.youtube.com m.youtube.com].freeze
  SHORT_HOST = "youtu.be".freeze
  PATH_TYPES = %w[shorts embed live].freeze

  def self.extract_id(url)
    new(url).video_id
  end

  def initialize(url)
    @url = url.to_s.strip
  end

  # 取り出せないときは nil を返す
  def video_id
    id = candidate_id
    id if id&.match?(VIDEO_ID_FORMAT)
  end

  private

  def candidate_id
    uri = parse_uri
    return if uri.nil?

    segments = uri.path.to_s.split("/").reject(&:empty?)
    host = uri.host.to_s.downcase

    if host == SHORT_HOST
      segments.first if segments.size == 1
    elsif YOUTUBE_HOSTS.include?(host)
      id_on_youtube(uri, segments)
    end
  end

  def id_on_youtube(uri, segments)
    if segments == %w[watch]
      query_value(uri, "v")
    elsif segments.size == 2 && PATH_TYPES.include?(segments.first)
      segments.last
    end
  end

  def parse_uri
    uri = URI.parse(@url)
    uri if uri.is_a?(URI::HTTP)
  rescue URI::InvalidURIError
    nil
  end

  def query_value(uri, key)
    URI.decode_www_form(uri.query.to_s).assoc(key)&.last
  rescue ArgumentError
    nil
  end
end

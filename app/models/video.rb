class Video < ApplicationRecord
  belongs_to :user
  belongs_to :category, optional: true

  before_validation :set_attributes_from_url, on: :create

  validates :url, presence: { message: "URL を入力してください" }
  validates :youtube_video_id, presence: { message: "YouTube の動画 URL を入力してください" }, if: :url?
  validates :youtube_video_id, uniqueness: { scope: :user_id, message: "この動画はすでに登録されています" }, if: :youtube_video_id?
  validates :title, presence: { message: "タイトルを入力してください" }, if: :url?

  scope :recent, -> { order(created_at: :desc, id: :desc) }

  paginates_per 20

  private

  # 登録時に URL から動画ID・タイトル・サムネイルを入れる（タイトルとサムネイルは空のときだけ）
  def set_attributes_from_url
    self.url = url.to_s.strip.presence
    self.youtube_video_id = YoutubeUrl.extract_id(url)
    self.title = url if title.blank?
    return if youtube_video_id.nil?

    self.thumbnail_url = "https://i.ytimg.com/vi/#{youtube_video_id}/hqdefault.jpg" if thumbnail_url.blank?
  end
end

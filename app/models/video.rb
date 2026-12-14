class Video < ApplicationRecord
  belongs_to :user
  belongs_to :category, optional: true

  before_validation :set_attributes_from_url, on: :create

  validates :url, presence: { message: "URL を入力してください" }
  validates :youtube_video_id, presence: { message: "YouTube の動画 URL を入力してください" }, if: :url?
  validates :youtube_video_id, uniqueness: { scope: :user_id, message: "この動画はすでに登録されています" }, if: :youtube_video_id?
  validates :title, presence: { message: "タイトルを入力してください" }, if: :url?
  validates :title, length: { maximum: 255, message: "タイトルは255文字以内で入力してください" }
  validates :memo, length: { maximum: 1000, message: "備考は1000文字以内で入力してください" }
  validate :category_must_belong_to_user, if: :will_save_change_to_category_id?

  scope :recent, -> { order(created_at: :desc, id: :desc) }

  paginates_per 20

  # 画面から登録するときに oEmbed で動画の情報を入れる。取得できたら true を返す
  def fetch_oembed
    video_id = YoutubeUrl.extract_id(url)
    return false if video_id.nil? || user.videos.exists?(youtube_video_id: video_id)

    info = YoutubeOembed.fetch(video_id)
    return false if info.nil?

    self.title = info[:title]
    self.channel_name = info[:channel_name]
    self.thumbnail_url = info[:thumbnail_url]
    true
  end

  private

  # 登録時に URL から動画ID・タイトル・サムネイルを入れる（タイトルとサムネイルは空のときだけ）
  def set_attributes_from_url
    self.url = url.to_s.strip.presence
    self.youtube_video_id = YoutubeUrl.extract_id(url)
    self.title = url if title.blank?
    return if youtube_video_id.nil?

    self.thumbnail_url = "https://i.ytimg.com/vi/#{youtube_video_id}/hqdefault.jpg" if thumbnail_url.blank?
  end

  # 自分のカテゴリだけ設定できる（他人のカテゴリ・存在しない ID はエラー）
  def category_must_belong_to_user
    return if category_id.nil? || user.nil?
    return if user.categories.exists?(id: category_id)

    errors.add(:category, "選択したカテゴリは設定できません")
  end
end

class Video < ApplicationRecord
  # 絞り込みで「未分類」を選んだときに送る値（#31）。カテゴリの ID（数字）と重ならない文字列にする
  UNCATEGORIZED = "none"

  belongs_to :user
  belongs_to :category, optional: true
  has_many :video_tags, dependent: :destroy
  has_many :tags, -> { oldest_first }, through: :video_tags

  before_validation :set_attributes_from_url, on: :create

  validates :url, presence: { message: "URL を入力してください" }
  validates :youtube_video_id, presence: { message: "YouTube の動画 URL を入力してください" }, if: :url?
  validates :youtube_video_id, uniqueness: { scope: :user_id, message: "この動画はすでに登録されています" }, if: :youtube_video_id?
  validates :title, presence: { message: "タイトルを入力してください" }, if: :url?
  validates :title, length: { maximum: 255, message: "タイトルは255文字以内で入力してください" }
  validates :memo, length: { maximum: 1000, message: "備考は1000文字以内で入力してください" }
  validate :category_must_belong_to_user, if: :will_save_change_to_category_id?
  validate :tags_must_belong_to_user

  scope :recent, -> { order(created_at: :desc, id: :desc) }

  # カテゴリのない動画（#31）
  scope :uncategorized, -> { where(category_id: nil) }
  # カテゴリの絞り込み（#29）。値が空なら条件をかけない。UNCATEGORIZED なら未分類の動画だけにする（#31）
  scope :with_category, ->(category_id) {
    if category_id == UNCATEGORIZED
      uncategorized
    elsif category_id.present?
      where(category_id: category_id)
    end
  }
  # 選んだタグがすべて付いている動画（AND）。動画を1行1本のまま絞るため、video_tags のサブクエリにする
  scope :with_all_tags, ->(tag_ids) {
    ids = Array(tag_ids).compact_blank.uniq
    where(id: VideoTag.where(tag_id: ids).group(:video_id).having("COUNT(*) = ?", ids.size).select(:video_id)) if ids.any?
  }
  # キーワード検索（#30）。空白（全角も）で区切った語が、すべてタイトルか備考に含まれる動画。大文字・小文字は区別しない
  scope :with_keyword, ->(keyword) {
    keyword.to_s.squish.split(" ").inject(all) do |videos, word|
      videos.where("videos.title ILIKE :word OR videos.memo ILIKE :word", word: "%#{sanitize_sql_like(word)}%")
    end
  }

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

  # 自分のタグだけ付けられる（他人のタグはエラー。存在しない ID は tag_ids= の時点で 404 になる）
  def tags_must_belong_to_user
    return if user.nil?
    return if tags.all? { |tag| tag.user_id == user_id }

    errors.add(:tags, "選択したタグは設定できません")
  end
end

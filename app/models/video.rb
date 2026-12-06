class Video < ApplicationRecord
  belongs_to :user
  belongs_to :category, optional: true

  validates :url, presence: true
  validates :youtube_video_id, presence: true, uniqueness: { scope: :user_id }
  validates :title, presence: true

  scope :recent, -> { order(created_at: :desc, id: :desc) }
end

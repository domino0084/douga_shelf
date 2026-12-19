class Tag < ApplicationRecord
  belongs_to :user
  has_many :video_tags, dependent: :destroy
  has_many :videos, through: :video_tags

  # 前後の空白（全角の空白も含む）を取り除く
  normalizes :name, with: ->(name) { name.gsub(/\A[[:space:]]+|[[:space:]]+\z/, "") }

  validates :name, presence: { message: "タグ名を入力してください" }
  validates :name, uniqueness: { scope: :user_id, message: "このタグ名はすでに登録されています" }
  validates :name, length: { maximum: 30, message: "タグ名は30文字以内で入力してください" }

  scope :oldest_first, -> { order(:created_at, :id) }
end

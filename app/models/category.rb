class Category < ApplicationRecord
  # 選択欄の「すべて」「未分類」と見分けがつかなくなるので、カテゴリ名に使えない名前（#31）
  RESERVED_NAMES = %w[すべて 未分類].freeze

  belongs_to :user
  has_many :videos, dependent: :nullify

  # 前後の空白（全角の空白も含む）を取り除く
  normalizes :name, with: ->(name) { name.gsub(/\A[[:space:]]+|[[:space:]]+\z/, "") }

  validates :name, presence: { message: "カテゴリ名を入力してください" }
  validates :name, uniqueness: { scope: :user_id, message: "このカテゴリ名はすでに登録されています" }
  validates :name, length: { maximum: 50, message: "カテゴリ名は50文字以内で入力してください" }
  validates :name, exclusion: { in: RESERVED_NAMES, message: "「%{value}」はカテゴリ名に使えません" }

  scope :oldest_first, -> { order(:created_at, :id) }
end

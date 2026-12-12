class Category < ApplicationRecord
  belongs_to :user
  has_many :videos, dependent: :nullify

  # 前後の空白（全角の空白も含む）を取り除く
  normalizes :name, with: ->(name) { name.gsub(/\A[[:space:]]+|[[:space:]]+\z/, "") }

  validates :name, presence: { message: "カテゴリ名を入力してください" }
  validates :name, uniqueness: { scope: :user_id, message: "このカテゴリ名はすでに登録されています" }
  validates :name, length: { maximum: 50, message: "カテゴリ名は50文字以内で入力してください" }

  scope :oldest_first, -> { order(:created_at, :id) }
end

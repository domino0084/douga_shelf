class VideoTag < ApplicationRecord
  belongs_to :video
  belongs_to :tag

  validates :tag_id, uniqueness: { scope: :video_id }
end

# 動画一覧の表から、動画の行と見出しを指定してセルの文字を取り出す（例：video_cell(video, "カテゴリ") → "AI"）
module VideoTableHelper
  def video_cell(video, heading)
    table = response.parsed_body.at_css("table.list-table")
    column = table.css("th").map { |th| th.text.strip }.index(heading)
    table.css("#video_#{video.id} > td")[column].text.squish
  end
end

RSpec.configure do |config|
  config.include VideoTableHelper, type: :request
end

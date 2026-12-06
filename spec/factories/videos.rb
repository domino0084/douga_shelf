FactoryBot.define do
  factory :video do
    user
    category { nil }
    sequence(:youtube_video_id) { |n| format("video%06d", n) }
    url { "https://www.youtube.com/watch?v=#{youtube_video_id}" }
    sequence(:title) { |n| "動画タイトル#{n}" }
    channel_name { "テストチャンネル" }
    thumbnail_url { "https://i.ytimg.com/vi/#{youtube_video_id}/hqdefault.jpg" }
    memo { nil }
  end
end

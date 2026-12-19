# 開発環境の確認用データ（bin/rails db:seed で投入する。何度実行しても重複しない）
return unless Rails.env.development?

test_user = User.find_or_create_by!(email_address: "test@example.com") { |user| user.password = "password" }
other_user = User.find_or_create_by!(email_address: "dev2@example.com") { |user| user.password = "password123" }

ai = test_user.categories.find_or_create_by!(name: "AI")
programming = test_user.categories.find_or_create_by!(name: "プログラミング")
other_ai = other_user.categories.find_or_create_by!(name: "AI")

videos = [
  { user: test_user, category: ai, youtube_video_id: "jOorxsNGCro", days_ago: 5,
    title: "【ホリエモン】もう時代は完全に変わりました。今すぐ知っておくべきAIの現実と次の戦略。",
    channel_name: "ホリエモン人生のヒント" },
  { user: test_user, category: ai, youtube_video_id: "_V7IF1XdNLQ", days_ago: 4,
    title: "【オントロジーとは】AI時代の常識／企業に求められる専門職”FDE”／現場の「暗黙知」がAIで受け継げる？／なぜ現場業務の自動化は進まない？／社内導入のコツ【PIVOT TECH】",
    channel_name: "PIVOT 公式チャンネル" },
  { user: test_user, category: programming, youtube_video_id: "ARWho4QGG9g", days_ago: 3, no_thumbnail: true,
    title: "【Claude Code活用法】4時間でMC野嶋専用のAIエージェントを構築／21時間の作業が10分に／ゼロ知識からでも挑戦できるAI講座",
    channel_name: "PIVOT 公式チャンネル" },
  { user: test_user, category: nil, youtube_video_id: "b3IgM7OzKsM", days_ago: 1,
    title: "【結論出しました】AI コーディング最強はどれ？5大ツールに同じコードを書かせて徹底比較｜Codex ｜ Cursor ｜ Claude Code｜ Gemini｜ GitHub",
    channel_name: "セイト先生 by AIプログラミングスクールSiiD" },
  { user: other_user, category: other_ai, youtube_video_id: "C2IlAXSEBuw", days_ago: 2,
    title: "【エンジニア1年目】AI活用術を全部公開｜調査・分析・設計を全部AIでやって変わったこと",
    channel_name: "エンジニア転職チャンネル【RUNTEQ公式】" }
]

videos.each do |attrs|
  attrs[:user].videos.find_or_create_by!(youtube_video_id: attrs[:youtube_video_id]) do |video|
    video.category = attrs[:category]
    video.url = "https://www.youtube.com/watch?v=#{attrs[:youtube_video_id]}"
    video.title = attrs[:title]
    video.channel_name = attrs[:channel_name]
    video.thumbnail_url = "https://i.ytimg.com/vi/#{attrs[:youtube_video_id]}/hqdefault.jpg" unless attrs[:no_thumbnail]
    video.created_at = attrs[:days_ago].days.ago
  end
end

claude_tag = test_user.tags.find_or_create_by!(name: "Claude")
rails_tag = test_user.tags.find_or_create_by!(name: "Rails")
other_user.tags.find_or_create_by!(name: "dev2のタグ")

# 動画へのタグ付け（すでに付いていれば何もしない）
{ "jOorxsNGCro" => [ claude_tag ], "ARWho4QGG9g" => [ claude_tag, rails_tag ], "b3IgM7OzKsM" => [ claude_tag, rails_tag ] }.each do |youtube_video_id, tags|
  video = test_user.videos.find_by!(youtube_video_id: youtube_video_id)
  tags.each { |tag| video.video_tags.find_or_create_by!(tag: tag) }
end

puts "seed: users=#{User.count}, categories=#{Category.count}, videos=#{Video.count}, tags=#{Tag.count}, video_tags=#{VideoTag.count}"

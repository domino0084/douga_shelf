FactoryBot.define do
  factory :video_tag do
    video
    tag { association :tag, user: video.user }
  end
end

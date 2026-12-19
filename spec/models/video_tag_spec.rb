require "rails_helper"

RSpec.describe VideoTag, type: :model do
  it "factory で作ったタグ付けは有効（動画とタグの持ち主は同じユーザー）" do
    video_tag = build(:video_tag)

    expect(video_tag).to be_valid
    expect(video_tag.tag.user).to eq video_tag.video.user
  end

  it "同じ動画に同じタグは2回付けられない" do
    video_tag = create(:video_tag)
    duplicate = build(:video_tag, video: video_tag.video, tag: video_tag.tag)

    expect(duplicate).not_to be_valid
  end
end

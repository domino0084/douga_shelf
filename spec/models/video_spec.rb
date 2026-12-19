require "rails_helper"

RSpec.describe Video, type: :model do
  let(:user) { create(:user) }
  let(:url) { "https://youtu.be/jOorxsNGCro?si=abcdef" }

  it "factory で作った動画は有効" do
    expect(build(:video)).to be_valid
  end

  describe "登録時に URL から値を入れる" do
    it "前後の空白を除いた URL・動画ID・タイトル・サムネイルが入る" do
      video = user.videos.create!(url: "  #{url}  ")

      expect(video.url).to eq url
      expect(video.youtube_video_id).to eq "jOorxsNGCro"
      expect(video.title).to eq url
      expect(video.thumbnail_url).to eq "https://i.ytimg.com/vi/jOorxsNGCro/hqdefault.jpg"
      expect(video.channel_name).to be_nil
    end

    it "タイトルとサムネイルがすでに入っていれば上書きしない" do
      video = user.videos.create!(url: url, title: "元のタイトル", thumbnail_url: "https://example.com/a.jpg")

      expect(video.title).to eq "元のタイトル"
      expect(video.thumbnail_url).to eq "https://example.com/a.jpg"
    end

    it "更新のときはタイトルを URL で上書きしない" do
      video = user.videos.create!(url: url)
      video.update!(title: "変更後のタイトル")

      expect(video.reload.title).to eq "変更後のタイトル"
    end
  end

  describe "バリデーション" do
    it "URL が空なら無効" do
      video = user.videos.build(url: "")

      expect(video).not_to be_valid
      expect(video.errors.map(&:message)).to eq [ "URL を入力してください" ]
    end

    it "YouTube の動画 URL でなければ無効" do
      video = user.videos.build(url: "https://example.com/")

      expect(video).not_to be_valid
      expect(video.errors.map(&:message)).to eq [ "YouTube の動画 URL を入力してください" ]
    end

    it "同じユーザーが形式の違う同じ動画を登録すると無効" do
      user.videos.create!(url: "https://www.youtube.com/watch?v=jOorxsNGCro&t=30s")
      video = user.videos.build(url: url)

      expect(video).not_to be_valid
      expect(video.errors.map(&:message)).to eq [ "この動画はすでに登録されています" ]
    end

    it "別のユーザーなら同じ動画を登録できる" do
      create(:user).videos.create!(url: url)

      expect(user.videos.build(url: url)).to be_valid
    end

    it "編集でタイトルを空にすると無効" do
      video = user.videos.create!(url: url)
      video.title = ""

      expect(video).not_to be_valid
      expect(video.errors.map(&:message)).to eq [ "タイトルを入力してください" ]
    end

    it "タイトルは255文字なら有効" do
      expect(build(:video, title: "あ" * 255)).to be_valid
    end

    it "タイトルが256文字なら無効" do
      video = build(:video, title: "あ" * 256)

      expect(video).not_to be_valid
      expect(video.errors.map(&:message)).to eq [ "タイトルは255文字以内で入力してください" ]
    end

    it "備考は1000文字なら有効" do
      expect(build(:video, memo: "い" * 1000)).to be_valid
    end

    it "備考が1001文字なら無効" do
      video = build(:video, memo: "い" * 1001)

      expect(video).not_to be_valid
      expect(video.errors.map(&:message)).to eq [ "備考は1000文字以内で入力してください" ]
    end

    it "自分のカテゴリなら設定できる" do
      video = create(:video, user: user)
      video.category = create(:category, user: user)

      expect(video).to be_valid
    end

    it "他のユーザーのカテゴリは設定できない" do
      video = create(:video, user: user)
      video.category = create(:category)

      expect(video).not_to be_valid
      expect(video.errors.map(&:message)).to eq [ "選択したカテゴリは設定できません" ]
    end

    it "存在しないカテゴリの ID は設定できない" do
      video = create(:video, user: user)
      video.category_id = 0

      expect(video).not_to be_valid
      expect(video.errors.map(&:message)).to eq [ "選択したカテゴリは設定できません" ]
    end

    it "自分のタグなら付けられる" do
      video = build(:video, user: user, tags: [ create(:tag, user: user) ])

      expect(video).to be_valid
    end

    it "他のユーザーのタグは付けられない" do
      video = build(:video, user: user, tags: [ create(:tag, user: user), create(:tag) ])

      expect(video).not_to be_valid
      expect(video.errors.map(&:message)).to eq [ "選択したタグは設定できません" ]
    end
  end
end

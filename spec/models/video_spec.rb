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
    it "ユーザーがなければ無効" do
      video = build(:video, user: nil)

      expect(video).not_to be_valid
      expect(video.errors[:user]).to be_present
    end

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

  describe "絞り込みのスコープ" do
    let(:ai) { create(:category, user: user, name: "AI") }
    let!(:claude) { create(:tag, user: user, name: "Claude") }
    let!(:rails) { create(:tag, user: user, name: "Rails") }
    let!(:ai_video) { create(:video, user: user, category: ai, tags: [ claude, rails ]) }
    let!(:claude_video) { create(:video, user: user, tags: [ claude ]) }
    let!(:plain_video) { create(:video, user: user) }

    it "with_category はそのカテゴリの動画だけを返す" do
      expect(user.videos.with_category(ai.id.to_s)).to eq [ ai_video ]
    end

    it "with_category は値が空なら絞り込まない" do
      expect(user.videos.with_category("")).to contain_exactly(ai_video, claude_video, plain_video)
    end

    it "uncategorized はカテゴリのない動画だけを返す" do
      expect(user.videos.uncategorized).to contain_exactly(claude_video, plain_video)
    end

    it "with_category に「未分類」の値を渡すと、カテゴリのない動画だけを返す" do
      expect(user.videos.with_category(Video::UNCATEGORIZED)).to contain_exactly(claude_video, plain_video)
    end

    it "with_all_tags はタグが1つなら、そのタグが付いた動画を返す" do
      expect(user.videos.with_all_tags([ claude.id.to_s ])).to contain_exactly(ai_video, claude_video)
    end

    it "with_all_tags はタグが2つなら、両方が付いた動画だけを返す（AND）" do
      expect(user.videos.with_all_tags([ "", claude.id.to_s, rails.id.to_s ])).to eq [ ai_video ]
    end

    it "with_all_tags は値が空なら絞り込まない" do
      expect(user.videos.with_all_tags([ "" ])).to contain_exactly(ai_video, claude_video, plain_video)
    end

    it "with_all_tags に他のユーザーのタグを指定すると0件" do
      expect(user.videos.with_all_tags([ create(:tag).id.to_s ])).to be_empty
    end
  end

  describe "キーワード検索のスコープ" do
    let!(:title_video) { create(:video, user: user, title: "Rails入門", memo: nil) }
    let!(:memo_video) { create(:video, user: user, title: "環境構築", memo: "railsの設定メモ") }
    let!(:symbol_video) { create(:video, user: user, title: "達成率100%", memo: "snake_case") }
    let!(:similar_video) { create(:video, user: user, title: "達成率100点", memo: "snakeXcase") }

    it "タイトルか備考に含まれる動画を返す（大文字・小文字を区別しない）" do
      expect(user.videos.with_keyword("RAILS")).to contain_exactly(title_video, memo_video)
    end

    it "備考にだけ含まれる言葉でも見つかる" do
      expect(user.videos.with_keyword("設定メモ")).to contain_exactly(memo_video)
    end

    it "空白で区切ると、すべての語を含む動画を返す（タイトルと備考に分かれていてもよい）" do
      expect(user.videos.with_keyword("環境 設定")).to contain_exactly(memo_video)
    end

    it "全角の空白や、前後の空白があっても同じ結果になる" do
      expect(user.videos.with_keyword("　環境　　設定 ")).to contain_exactly(memo_video)
    end

    it "% と _ を普通の文字として検索する" do
      expect(user.videos.with_keyword("100%")).to contain_exactly(symbol_video)
      expect(user.videos.with_keyword("e_c")).to contain_exactly(symbol_video)
    end

    it "全角と半角は区別する" do
      expect(user.videos.with_keyword("ＲＡＩＬＳ")).to be_empty
    end

    it "空や空白だけなら絞り込まない" do
      [ nil, "", " 　 " ].each do |blank|
        expect(user.videos.with_keyword(blank)).to contain_exactly(title_video, memo_video, symbol_video, similar_video)
      end
    end
  end
end

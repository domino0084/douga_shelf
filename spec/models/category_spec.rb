require "rails_helper"

RSpec.describe Category, type: :model do
  let(:user) { create(:user) }

  it "factory で作ったカテゴリは有効" do
    expect(build(:category)).to be_valid
  end

  describe "名前の前後の空白" do
    it "半角・全角の空白を取り除いて保存する（途中の空白は残す）" do
      category = create(:category, user: user, name: " 　AI 入門　 ")
      expect(category.reload.name).to eq "AI 入門"
    end
  end

  describe "バリデーション" do
    it "名前が空なら無効" do
      category = build(:category, user: user, name: "")
      expect(category).not_to be_valid
      expect(category.errors.map(&:message)).to eq [ "カテゴリ名を入力してください" ]
    end

    it "名前が空白だけなら無効" do
      category = build(:category, user: user, name: " 　")
      expect(category).not_to be_valid
      expect(category.errors.map(&:message)).to eq [ "カテゴリ名を入力してください" ]
    end

    it "同じユーザーで同じ名前なら無効" do
      create(:category, user: user, name: "AI")
      category = build(:category, user: user, name: "AI")
      expect(category).not_to be_valid
      expect(category.errors.map(&:message)).to eq [ "このカテゴリ名はすでに登録されています" ]
    end

    it "前後の空白だけが違う名前も重複として無効" do
      create(:category, user: user, name: "AI")
      category = build(:category, user: user, name: "　AI ")
      expect(category).not_to be_valid
      expect(category.errors.map(&:message)).to eq [ "このカテゴリ名はすでに登録されています" ]
    end

    it "別のユーザーなら同じ名前でも有効" do
      create(:category, name: "AI")
      expect(build(:category, user: user, name: "AI")).to be_valid
    end

    it "名前が50文字なら有効" do
      expect(build(:category, user: user, name: "あ" * 50)).to be_valid
    end

    it "名前が51文字なら無効" do
      category = build(:category, user: user, name: "あ" * 51)
      expect(category).not_to be_valid
      expect(category.errors.map(&:message)).to eq [ "カテゴリ名は50文字以内で入力してください" ]
    end
  end

  describe ".oldest_first" do
    it "作成順（古い順）に並ぶ" do
      newer = create(:category, user: user, created_at: 1.day.ago)
      older = create(:category, user: user, created_at: 2.days.ago)
      expect(user.categories.oldest_first).to eq [ older, newer ]
    end
  end

  describe "削除" do
    it "そのカテゴリの動画は残り、未分類（category_id が nil）になる" do
      category = create(:category, user: user)
      other_category = create(:category, user: user)
      video = create(:video, user: user, category: category)
      other_video = create(:video, user: user, category: other_category)

      expect { category.destroy! }.not_to change(Video, :count)
      expect(video.reload.category_id).to be_nil
      expect(other_video.reload.category).to eq other_category
    end
  end
end

require "rails_helper"

RSpec.describe Tag, type: :model do
  let(:user) { create(:user) }

  it "factory で作ったタグは有効" do
    expect(build(:tag)).to be_valid
  end

  describe "名前の前後の空白" do
    it "半角・全角の空白を取り除いて保存する（途中の空白は残す）" do
      tag = create(:tag, user: user, name: " 　Claude Code　 ")
      expect(tag.reload.name).to eq "Claude Code"
    end
  end

  describe "バリデーション" do
    it "名前が空なら無効" do
      tag = build(:tag, user: user, name: "")
      expect(tag).not_to be_valid
      expect(tag.errors.map(&:message)).to eq [ "タグ名を入力してください" ]
    end

    it "名前が空白だけなら無効" do
      tag = build(:tag, user: user, name: " 　")
      expect(tag).not_to be_valid
      expect(tag.errors.map(&:message)).to eq [ "タグ名を入力してください" ]
    end

    it "同じユーザーで同じ名前なら無効" do
      create(:tag, user: user, name: "Claude")
      tag = build(:tag, user: user, name: "Claude")
      expect(tag).not_to be_valid
      expect(tag.errors.map(&:message)).to eq [ "このタグ名はすでに登録されています" ]
    end

    it "前後の空白だけが違う名前も重複として無効" do
      create(:tag, user: user, name: "Claude")
      tag = build(:tag, user: user, name: "　Claude ")
      expect(tag).not_to be_valid
      expect(tag.errors.map(&:message)).to eq [ "このタグ名はすでに登録されています" ]
    end

    it "別のユーザーなら同じ名前でも有効" do
      create(:tag, name: "Claude")
      expect(build(:tag, user: user, name: "Claude")).to be_valid
    end

    it "名前が30文字なら有効" do
      expect(build(:tag, user: user, name: "あ" * 30)).to be_valid
    end

    it "名前が31文字なら無効" do
      tag = build(:tag, user: user, name: "あ" * 31)
      expect(tag).not_to be_valid
      expect(tag.errors.map(&:message)).to eq [ "タグ名は30文字以内で入力してください" ]
    end
  end

  describe ".oldest_first" do
    it "作成順（古い順）に並ぶ" do
      newer = create(:tag, user: user, created_at: 1.day.ago)
      older = create(:tag, user: user, created_at: 2.days.ago)
      expect(user.tags.oldest_first).to eq [ older, newer ]
    end
  end
end

require "rails_helper"

RSpec.describe VideoFilter do
  # 画面から送られるパラメーターと同じ形で作る
  def build_filter(values = {})
    described_class.new(ActionController::Parameters.new(values))
  end

  describe "条件の読み取り" do
    it "条件がなければ、どれも空になる" do
      filter = build_filter

      expect(filter.keyword).to be_nil
      expect(filter.category_id).to be_nil
      expect(filter.tag_ids).to eq []
    end

    it "キーワードの余分な空白（全角も含む）と、空のタグを取り除く" do
      filter = build_filter(keyword: "　Rails　 入門 ", category_id: "1", tag_ids: [ "", "2" ])

      expect(filter.keyword).to eq "Rails 入門"
      expect(filter.category_id).to eq "1"
      expect(filter.tag_ids).to eq [ "2" ]
    end

    it "形の違う値は取り除く" do
      filter = build_filter(keyword: [ "Rails" ], category_id: [ "1" ], tag_ids: "2")

      expect(filter.keyword).to be_nil
      expect(filter.category_id).to be_nil
      expect(filter.tag_ids).to eq []
    end
  end

  describe "#active?" do
    it "条件がないときや、空の値だけのときは false" do
      expect(build_filter).not_to be_active
      expect(build_filter(keyword: " 　", category_id: "", tag_ids: [ "" ], page: "2")).not_to be_active
    end

    [ { keyword: "Rails" }, { category_id: "none" }, { tag_ids: [ "2" ] } ].each do |values|
      it "#{values} だけでも true" do
        expect(build_filter(values)).to be_active
      end
    end
  end

  describe "#to_params" do
    it "指定された条件だけを返す" do
      expect(build_filter(keyword: "Rails", category_id: "", tag_ids: [ "" ], page: "2").to_params).to eq(keyword: "Rails")
    end

    it "すべて指定すると、3つとも返す" do
      values = { keyword: "Rails", category_id: "1", tag_ids: [ "2", "3" ] }

      expect(build_filter(values).to_params).to eq values
    end
  end

  describe "#apply" do
    let(:user) { create(:user) }
    let(:ai) { create(:category, user: user) }
    let(:beginner) { create(:tag, user: user) }
    let!(:matched) { create(:video, user: user, title: "Rails 入門", category: ai, tags: [ beginner ]) }
    let!(:other_title) { create(:video, user: user, title: "料理", category: ai, tags: [ beginner ]) }
    let!(:other_category) { create(:video, user: user, title: "Rails 応用", tags: [ beginner ]) }
    let!(:other_tag) { create(:video, user: user, title: "Rails 基礎", category: ai) }

    it "条件がなければ、渡された動画をすべて返す" do
      expect(build_filter.apply(user.videos)).to contain_exactly(matched, other_title, other_category, other_tag)
    end

    it "すべての条件に一致する動画だけを返す" do
      filter = build_filter(keyword: "Rails", category_id: ai.id.to_s, tag_ids: [ beginner.id.to_s ])

      expect(filter.apply(user.videos)).to contain_exactly(matched)
    end
  end
end

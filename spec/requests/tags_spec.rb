require "rails_helper"

RSpec.describe "Tags", type: :request do
  let!(:user) { create(:user) }

  def log_in(user)
    post session_path, params: { email_address: user.email_address, password: "password" }
  end

  def post_tag(name)
    post tags_path, params: { tag: { name: name } }
  end

  describe "GET /tags" do
    context "ログインしていない場合" do
      it "ログイン画面に移動する" do
        get tags_path
        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログイン中の場合" do
      before { log_in(user) }

      it "自分のタグだけを作成順に表示する" do
        create(:tag, user: user, name: "新しいタグ", created_at: 1.day.ago)
        create(:tag, user: user, name: "古いタグ", created_at: 2.days.ago)
        create(:tag, name: "他人のタグ")

        get tags_path
        expect(response).to have_http_status(:ok)
        expect(response.body.index("古いタグ")).to be < response.body.index("新しいタグ")
        expect(response.body).not_to include("他人のタグ")
      end

      it "タグが0件のときは案内の文を表示する" do
        get tags_path
        expect(response.body).to include("まだタグがありません")
      end

      it "ヘッダーにタグ画面へのリンクがある" do
        get videos_path
        expect(response.body).to include(%(href="#{tags_path}"))
      end
    end
  end

  describe "POST /tags" do
    context "ログインしていない場合" do
      it "追加せず、ログイン画面に移動する" do
        expect { post_tag("Claude") }.not_to change(Tag, :count)
        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログイン中の場合" do
      before { log_in(user) }

      it "タグを追加し、一覧にお知らせと名前を表示する（完了条件）" do
        expect { post_tag("　Claude ") }.to change(user.tags, :count).by(1)
        expect(response).to redirect_to(tags_path)
        follow_redirect!
        expect(response.body).to include("タグを追加しました")
        expect(user.tags.sole.name).to eq "Claude"
        expect(response.body).to include(">Claude</span>")
      end

      it "名前が空白だけなら追加せず、422 でエラーを表示する" do
        expect { post_tag("　") }.not_to change(Tag, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("タグ名を入力してください")
      end

      it "同じ名前のタグは追加できない（完了条件）" do
        create(:tag, user: user, name: "Claude")
        expect { post_tag("Claude") }.not_to change(Tag, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("このタグ名はすでに登録されています")
        expect(response.body).to include('value="Claude"')
      end

      it "31文字の名前は追加できない" do
        expect { post_tag("あ" * 31) }.not_to change(Tag, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("タグ名は30文字以内で入力してください")
      end
    end
  end
end

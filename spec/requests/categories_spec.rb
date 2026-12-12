require "rails_helper"

RSpec.describe "Categories", type: :request do
  let!(:user) { create(:user) }

  def log_in(user)
    post session_path, params: { email_address: user.email_address, password: "password" }
  end

  def post_category(name)
    post categories_path, params: { category: { name: name } }
  end

  describe "GET /categories" do
    context "ログインしていない場合" do
      it "ログイン画面に移動する" do
        get categories_path
        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログイン中の場合" do
      before { log_in(user) }

      it "自分のカテゴリだけを作成順に表示する" do
        create(:category, user: user, name: "新しいカテゴリ", created_at: 1.day.ago)
        create(:category, user: user, name: "古いカテゴリ", created_at: 2.days.ago)
        create(:category, name: "他人のカテゴリ")

        get categories_path
        expect(response).to have_http_status(:ok)
        expect(response.body.index("古いカテゴリ")).to be < response.body.index("新しいカテゴリ")
        expect(response.body).not_to include("他人のカテゴリ")
      end

      it "カテゴリが0件のときは案内の文を表示する" do
        get categories_path
        expect(response.body).to include("まだカテゴリがありません")
      end

      it "ヘッダーにカテゴリ画面へのリンクがある" do
        get videos_path
        expect(response.body).to include(%(href="#{categories_path}"))
      end
    end
  end

  describe "POST /categories" do
    context "ログインしていない場合" do
      it "追加せず、ログイン画面に移動する" do
        expect { post_category("AI") }.not_to change(Category, :count)
        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログイン中の場合" do
      before { log_in(user) }

      it "カテゴリを追加し、一覧にお知らせと名前を表示する" do
        expect { post_category("　AI ") }.to change(user.categories, :count).by(1)
        expect(response).to redirect_to(categories_path)
        follow_redirect!
        expect(response.body).to include("カテゴリを追加しました")
        expect(user.categories.sole.name).to eq "AI"
        expect(response.body).to include(">AI</li>")
      end

      it "名前が空白だけなら追加せず、422 でエラーを表示する" do
        expect { post_category("　") }.not_to change(Category, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("カテゴリ名を入力してください")
      end

      it "同じ名前のカテゴリは追加できない" do
        create(:category, user: user, name: "AI")
        expect { post_category("AI") }.not_to change(Category, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("このカテゴリ名はすでに登録されています")
        expect(response.body).to include('value="AI"')
      end

      it "51文字の名前は追加できない" do
        expect { post_category("あ" * 51) }.not_to change(Category, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("カテゴリ名は50文字以内で入力してください")
      end
    end
  end
end

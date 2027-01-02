require "rails_helper"

RSpec.describe "Sessions", type: :request do
  let(:user) { create(:user) }

  describe "GET /session/new" do
    it "ログイン画面を表示できる" do
      get new_session_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("<h1>ログイン</h1>", "新規登録はこちら")
    end
  end

  describe "POST /session" do
    context "メールアドレスとパスワードが正しいとき" do
      it "ログインして動画一覧にリダイレクトする" do
        post session_path, params: { email_address: user.email_address, password: "password" }
        expect(response).to redirect_to(videos_path)
      end

      it "ログイン前に開こうとしたページがあれば、ログイン後にそのページへ移動する" do
        get categories_path
        post session_path, params: { email_address: user.email_address, password: "password" }
        expect(response).to redirect_to(categories_path)
      end
    end

    context "パスワードが間違っているとき" do
      it "ログイン画面にリダイレクトする" do
        post session_path, params: { email_address: user.email_address, password: "wrong_password" }
        expect(response).to redirect_to(new_session_path)
      end

      it "エラーを表示し、ログインしていないままになる" do
        post session_path, params: { email_address: user.email_address, password: "wrong_password" }
        follow_redirect!
        expect(response.body).to include("メールアドレスまたはパスワードが正しくありません")

        get videos_path
        expect(response).to redirect_to(new_session_path)
      end
    end
  end

  describe "DELETE /session" do
    it "ログアウトしてトップページにリダイレクトし、動画一覧は見られなくなる" do
      post session_path, params: { email_address: user.email_address, password: "password" }
      delete session_path
      expect(response).to redirect_to(root_path)

      get videos_path
      expect(response).to redirect_to(new_session_path)
    end
  end
end

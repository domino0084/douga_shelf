require "rails_helper"

RSpec.describe "Users", type: :request do
  describe "GET /users/new" do
    it "ログインしていなくても登録画面を表示できる" do
      get new_user_path
      expect(response).to have_http_status(:ok)
    end
  end

  describe "POST /users" do
    let(:valid_params) do
      { user: { email_address: "new@example.com", password: "password", password_confirmation: "password" } }
    end

    context "入力が正しいとき" do
      it "ユーザーが1人増え、動画一覧へ移動する" do
        expect { post users_path, params: valid_params }.to change(User, :count).by(1)
        expect(response).to redirect_to(videos_path)
      end

      it "登録後はそのままログイン状態になる" do
        post users_path, params: valid_params
        get videos_path
        expect(response).to have_http_status(:ok)
      end
    end

    context "登録済みのメールアドレスのとき" do
      before { create(:user, email_address: "new@example.com") }

      it "ユーザーは増えず、エラーを表示する" do
        expect { post users_path, params: valid_params }.not_to change(User, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("Email address has already been taken")
      end
    end

    context "パスワードが短いとき" do
      it "ユーザーは増えず、エラーを表示する" do
        params = { user: { email_address: "new@example.com", password: "short", password_confirmation: "short" } }
        expect { post users_path, params: params }.not_to change(User, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("Password is too short")
      end
    end

    context "確認用のパスワードが一致しないとき" do
      it "ユーザーは増えず、エラーを表示する" do
        params = { user: { email_address: "new@example.com", password: "password", password_confirmation: "different" } }
        expect { post users_path, params: params }.not_to change(User, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.parsed_body.at_css(".errors").text).to include("Password confirmation doesn't match Password")
      end
    end
  end
end

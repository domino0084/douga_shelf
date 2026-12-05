require "rails_helper"

RSpec.describe "Videos", type: :request do
  describe "GET /videos" do
    context "ログインしていないとき" do
      it "ログイン画面にリダイレクトする" do
        get videos_path
        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログインしているとき" do
      let(:user) { create(:user) }

      before do
        post session_path, params: { email_address: user.email_address, password: "password" }
      end

      it "動画一覧を表示できる" do
        get videos_path
        expect(response).to have_http_status(:ok)
      end
    end
  end
end

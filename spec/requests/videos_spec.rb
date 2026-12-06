require "rails_helper"

RSpec.describe "Videos", type: :request do
  let!(:user) { create(:user) }

  def log_in(user)
    post session_path, params: { email_address: user.email_address, password: "password" }
  end

  describe "GET /videos" do
    context "ログインしていない場合" do
      it "ログイン画面にリダイレクトする" do
        get videos_path
        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログイン中の場合" do
      before { log_in(user) }

      it "動画が0件のとき、まだ登録されていないことを表示する" do
        get videos_path
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("まだ動画が登録されていません")
      end

      it "自分の動画だけを表示する（完了条件）" do
        create(:video, user: user, title: "自分の動画")
        create(:video, title: "他人の動画")
        get videos_path
        expect(response.body).to include("自分の動画")
        expect(response.body).not_to include("他人の動画")
      end

      it "新しい順に表示する" do
        create(:video, user: user, title: "古い動画", created_at: 2.days.ago)
        create(:video, user: user, title: "新しい動画", created_at: 1.day.ago)
        get videos_path
        expect(response.body.index("新しい動画")).to be < response.body.index("古い動画")
      end

      it "サムネイル・タイトル・チャンネル名・カテゴリ・登録日（日本時間）を表示する" do
        category = create(:category, user: user, name: "AI")
        # UTC の 11/30 16:00 は日本時間の 12/01 01:00
        video = create(:video, user: user, category: category, title: "表示確認の動画",
                               channel_name: "確認チャンネル", created_at: Time.utc(2026, 11, 30, 16, 0))
        get videos_path
        expect(response.body).to include(video.thumbnail_url, "表示確認の動画", "確認チャンネル",
                                         "カテゴリ：AI", "登録日：2026/12/01")
      end

      it "カテゴリがなければ未分類、サムネイルがなければ No Image と表示する" do
        create(:video, user: user, category: nil, thumbnail_url: nil)
        get videos_path
        expect(response.body).to include("カテゴリ：未分類", "No Image")
      end
    end
  end
end

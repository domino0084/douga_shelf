require "rails_helper"

RSpec.describe "Accounts", type: :request do
  let!(:user) { create(:user, email_address: "old@example.com") }

  def log_in(email_address)
    post session_path, params: { email_address: email_address, password: "password" }
  end

  def update_email(email_address, current_password: "password")
    patch account_path, params: { user: { email_address: email_address }, current_password: current_password }
  end

  describe "GET /account/edit" do
    it "ログインしていないとログイン画面にリダイレクトする" do
      get edit_account_path
      expect(response).to redirect_to(new_session_path)
    end

    it "ログイン中は今のメールアドレスが入った画面を表示する" do
      log_in("old@example.com")
      get edit_account_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("old@example.com")
    end
  end

  describe "PATCH /account" do
    it "ログインしていないとログイン画面にリダイレクトし、変更されない" do
      update_email("new@example.com")
      expect(response).to redirect_to(new_session_path)
      expect(user.reload.email_address).to eq("old@example.com")
    end

    context "ログイン中" do
      before { log_in("old@example.com") }

      it "正しい入力でメールアドレスを変更し、新しいアドレスでだけログインできる" do
        update_email("new@example.com")
        expect(response).to redirect_to(edit_account_path)
        follow_redirect!
        expect(response.body).to include("メールアドレスを変更しました")
        expect(user.reload.email_address).to eq("new@example.com")

        delete session_path
        log_in("old@example.com")
        expect(response).to redirect_to(new_session_path)
        log_in("new@example.com")
        expect(response).to redirect_to(videos_path)
      end

      it "現在のパスワードが違うと422になり、変更されない" do
        update_email("new@example.com", current_password: "wrong_password")
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("現在のパスワードが正しくありません")
        expect(user.reload.email_address).to eq("old@example.com")
      end

      it "登録済みのメールアドレスだと422になり、変更されない" do
        create(:user, email_address: "taken@example.com")
        update_email("taken@example.com")
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("メールアドレスはすでに登録されています")
        expect(user.reload.email_address).to eq("old@example.com")
      end

      it "形式が正しくないと422になり、変更されない" do
        update_email("abc")
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("メールアドレスは正しい形式で入力してください")
        expect(user.reload.email_address).to eq("old@example.com")
      end
    end
  end
end

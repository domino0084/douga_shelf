require "rails_helper"

RSpec.describe User, type: :model do
  describe "factory" do
    it "factory で作成したユーザーは有効" do
      expect(build(:user)).to be_valid
    end
  end

  describe "メールアドレスのバリデーション" do
    it "空だと無効" do
      user = build(:user, email_address: "")
      expect(user).not_to be_valid
      expect(user.errors[:email_address]).to include("を入力してください")
    end

    it "形式が不正だと無効" do
      user = build(:user, email_address: "abc")
      expect(user).not_to be_valid
      expect(user.errors[:email_address]).to include("は正しい形式で入力してください")
    end

    it "登録済みのメールアドレスは無効" do
      create(:user, email_address: "taken@example.com")
      user = build(:user, email_address: "taken@example.com")
      expect(user).not_to be_valid
      expect(user.errors[:email_address]).to include("はすでに登録されています")
    end

    it "大文字・前後の空白が違うだけでも重複として無効" do
      create(:user, email_address: "taken@example.com")
      user = build(:user, email_address: " TAKEN@example.com ")
      expect(user).not_to be_valid
      expect(user.errors[:email_address]).to include("はすでに登録されています")
    end
  end

  describe "パスワードのバリデーション" do
    it "新規作成時に空だと無効" do
      user = build(:user, password: nil)
      expect(user).not_to be_valid
      expect(user.errors[:password]).to include("を入力してください")
    end

    it "7文字だと無効" do
      user = build(:user, password: "a" * 7)
      expect(user).not_to be_valid
      expect(user.errors[:password]).to include("は8文字以上で入力してください")
    end

    it "8文字だと有効" do
      expect(build(:user, password: "a" * 8)).to be_valid
    end

    it "確認欄が一致しないと無効" do
      user = build(:user, password: "password", password_confirmation: "different")
      expect(user).not_to be_valid
      expect(user.errors[:password_confirmation]).to include("とパスワードの入力が一致しません")
    end

    it "保存済みのユーザーはパスワードなしでメールアドレスを変更できる" do
      saved_user = User.find(create(:user).id)
      expect(saved_user.password).to be_nil
      expect(saved_user.update(email_address: "changed@example.com")).to be true
    end
  end

  describe "メールアドレスの正規化" do
    it "保存すると小文字になり、前後の空白が消える" do
      user = create(:user, email_address: "  MixedCase@Example.COM ")
      expect(user.reload.email_address).to eq("mixedcase@example.com")
    end
  end
end

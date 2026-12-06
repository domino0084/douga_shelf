class AccountsController < ApplicationController
  before_action :set_user

  def edit
  end

  def update
    unless @user.authenticate(params[:current_password].to_s)
      @user.errors.add(:base, "現在のパスワードが正しくありません")
      render :edit, status: :unprocessable_content
      return
    end

    if @user.update(account_params)
      redirect_to edit_account_path, notice: "メールアドレスを変更しました"
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_user
    @user = Current.user
  end

  def account_params
    params.expect(user: %i[email_address])
  end
end

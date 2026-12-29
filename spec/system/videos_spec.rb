require "rails_helper"

# 画面をまたぐ主な操作を、本物のブラウザで確かめる（#32）
RSpec.describe "動画の整理", type: :system do
  let!(:user) { create(:user) }

  def log_in(user)
    visit new_session_path
    fill_in "email_address", with: user.email_address
    fill_in "password", with: "password"
    click_button "Sign in"
    expect(page).to have_css("h1", text: "動画一覧")
  end

  # 動画一覧の表から、タイトルを指定して行を探す
  def video_row(title)
    find("tbody tr", text: title)
  end

  it "ログイン → 動画登録 → カテゴリとタグの設定 → 絞り込み → 削除を続けて操作できる" do
    create(:category, user: user, name: "AI")
    create(:tag, user: user, name: "入門")
    create(:video, user: user, title: "ほかの動画")
    stub_request(:get, "https://www.youtube.com/oembed")
      .with(query: { url: "https://www.youtube.com/watch?v=jOorxsNGCro", format: "json" })
      .to_return(status: 200, body: { title: "登録した動画", author_name: "登録したチャンネル" }.to_json)

    log_in(user)

    # 動画登録
    fill_in "YouTube の URL", with: "https://youtu.be/jOorxsNGCro"
    click_button "登録する"
    expect(page).to have_css(".notice", text: "動画を登録しました")
    expect(page).to have_text("全 2 件")

    # カテゴリとタグの設定
    video_row("登録した動画").click_link("詳細")
    expect(page).to have_css("h1", text: "動画の詳細")
    select "AI", from: "カテゴリ"
    check "入門"
    click_button "保存する"
    expect(page).to have_css(".notice", text: "動画を更新しました")
    click_link "動画一覧に戻る"
    expect(page).to have_css("tbody tr", text: /登録した動画.*AI.*入門/m)

    # 絞り込み
    select "AI", from: "カテゴリ"
    check "入門"
    click_button "絞り込む"
    expect(page).to have_text("該当 1 件")
    expect(page).to have_text("登録した動画")
    expect(page).to have_no_text("ほかの動画")

    # 削除（確認ダイアログで OK を押す）
    accept_confirm("動画「登録した動画」を削除しますか？") do
      video_row("登録した動画").click_button("削除")
    end
    expect(page).to have_css(".notice", text: "動画を削除しました")
    expect(page).to have_text("条件に一致する動画はありません。")

    # ほかの動画は残っている
    click_link "絞り込みを解除"
    expect(page).to have_text("全 1 件")
    expect(page).to have_text("ほかの動画")
  end

  it "確認ダイアログでキャンセルすると、動画は削除されない" do
    create(:video, user: user, title: "残したい動画")
    log_in(user)

    dismiss_confirm("動画「残したい動画」を削除しますか？") do
      video_row("残したい動画").click_button("削除")
    end

    visit videos_path
    expect(page).to have_text("全 1 件")
    expect(page).to have_text("残したい動画")
  end
end

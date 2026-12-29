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

      it "一覧はテーブルで、操作の列が左端にある（#67 の完了条件）" do
        create(:category, user: user, name: "AI")

        get categories_path
        expect(response.body.scan(%r{<th[^>]*>([^<]+)</th>}).flatten).to eq %w[操作 カテゴリ名]
        expect(response.body.index(">編集</a>")).to be < response.body.index(">AI</span>")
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
        expect(response.body).to include(">AI</span>")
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

      it "「未分類」という名前のカテゴリは追加できない" do
        expect { post_category("未分類") }.not_to change(Category, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("「未分類」はカテゴリ名に使えません")
      end
    end
  end

  describe "GET /categories/:id/edit" do
    let!(:category) { create(:category, user: user, name: "AI") }

    context "ログインしていない場合" do
      it "ログイン画面に移動する" do
        get edit_category_path(category)
        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログイン中の場合" do
      before { log_in(user) }

      it "一覧の各行に変更画面へのリンクがある" do
        get categories_path
        expect(response.body).to include(%(href="#{edit_category_path(category)}"))
      end

      it "自分のカテゴリの変更画面を、現在の名前を入れて表示する" do
        get edit_category_path(category)
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("現在の名前：AI")
        expect(response.body).to include('value="AI"')
        expect(response.body).to include('name="_method" value="patch"')
      end

      it "他人のカテゴリは 404" do
        get edit_category_path(create(:category))
        expect(response).to have_http_status(:not_found)
      end

      it "存在しない ID は 404" do
        get edit_category_path(0)
        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "PATCH /categories/:id" do
    let!(:category) { create(:category, user: user, name: "AI") }

    def patch_category(target, name)
      patch category_path(target), params: { category: { name: name } }
    end

    context "ログインしていない場合" do
      it "変更せず、ログイン画面に移動する" do
        patch_category(category, "AI入門")
        expect(response).to redirect_to(new_session_path)
        expect(category.reload.name).to eq "AI"
      end
    end

    context "ログイン中の場合" do
      before { log_in(user) }

      it "名前を変更すると、一覧と動画の表示に反映される" do
        video = create(:video, user: user, category: category)
        patch_category(category, "　AI入門 ")
        expect(response).to redirect_to(categories_path)
        expect(category.reload.name).to eq "AI入門"

        follow_redirect!
        expect(response.body).to include("カテゴリ名を変更しました")
        expect(response.body).to include(">AI入門</span>")

        get videos_path
        expect(response.body).to include("カテゴリ：AI入門")
        get video_path(video)
        expect(response.body).to include(%(<option selected="selected" value="#{category.id}">AI入門</option>))
      end

      it "名前を変えずに保存しても成功する" do
        patch_category(category, "AI")
        expect(response).to redirect_to(categories_path)
        expect(category.reload.name).to eq "AI"
      end

      it "他人のカテゴリは 404 で、変更しない" do
        other = create(:category, name: "他人のカテゴリ")
        patch_category(other, "変更後の名前")
        expect(response).to have_http_status(:not_found)
        expect(other.reload.name).to eq "他人のカテゴリ"
      end

      it "名前が空白だけなら変更せず、422 でエラーを表示する" do
        patch_category(category, "　")
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("カテゴリ名を入力してください")
        expect(response.body).to include("現在の名前：AI")
        expect(category.reload.name).to eq "AI"
      end

      it "同じユーザーの別のカテゴリと同じ名前には変更できない" do
        create(:category, user: user, name: "健康")
        patch_category(category, "健康")
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("このカテゴリ名はすでに登録されています")
        expect(response.body).to include("現在の名前：AI")
        expect(response.body).to include('value="健康"')
        expect(category.reload.name).to eq "AI"
      end

      it "51文字の名前には変更できない" do
        patch_category(category, "あ" * 51)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("カテゴリ名は50文字以内で入力してください")
        expect(category.reload.name).to eq "AI"
      end
    end
  end

  describe "DELETE /categories/:id" do
    let!(:category) { create(:category, user: user, name: "AI") }

    context "ログインしていない場合" do
      it "削除せず、ログイン画面に移動する" do
        expect { delete category_path(category) }.not_to change(Category, :count)
        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログイン中の場合" do
      before { log_in(user) }

      it "一覧の各行に確認ダイアログ付きの削除ボタンがある" do
        get categories_path
        expect(response.body).to include(%(action="#{category_path(category)}"))
        expect(response.body).to include('name="_method" value="delete"')
        expect(response.body).to include('data-turbo-confirm="カテゴリ「AI」を削除しますか？このカテゴリの動画は未分類になります"')
      end

      it "自分のカテゴリを削除すると、303 で一覧に移動し、一覧から消える" do
        expect { delete category_path(category) }.to change(user.categories, :count).by(-1)
        expect(response).to have_http_status(:see_other)
        expect(response).to redirect_to(categories_path)

        follow_redirect!
        expect(response.body).to include("カテゴリを削除しました")
        expect(response.body).not_to include(">AI</span>")
      end

      it "削除したカテゴリの動画は残り、未分類として表示される" do
        video = create(:video, user: user, category: category)
        expect { delete category_path(category) }.not_to change(Video, :count)
        expect(video.reload.category_id).to be_nil

        get videos_path
        expect(response.body).to include("カテゴリ：未分類")
        expect(response.body).not_to include("カテゴリ：AI")
        get video_path(video)
        expect(response.body).to include(%(<option value="">未分類</option>))
        expect(response.body).not_to include(%(selected="selected"))
      end

      it "他人のカテゴリは 404 で、削除しない" do
        other = create(:category)
        expect { delete category_path(other) }.not_to change(Category, :count)
        expect(response).to have_http_status(:not_found)
      end

      it "存在しない ID は 404" do
        delete category_path(0)
        expect(response).to have_http_status(:not_found)
      end
    end
  end
end

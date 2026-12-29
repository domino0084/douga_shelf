require "rails_helper"

RSpec.describe "Tags", type: :request do
  let!(:user) { create(:user) }

  def log_in(user)
    post session_path, params: { email_address: user.email_address, password: "password" }
  end

  def post_tag(name)
    post tags_path, params: { tag: { name: name } }
  end

  describe "GET /tags" do
    context "ログインしていない場合" do
      it "ログイン画面に移動する" do
        get tags_path
        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログイン中の場合" do
      before { log_in(user) }

      it "自分のタグだけを作成順に表示する" do
        create(:tag, user: user, name: "新しいタグ", created_at: 1.day.ago)
        create(:tag, user: user, name: "古いタグ", created_at: 2.days.ago)
        create(:tag, name: "他人のタグ")

        get tags_path
        expect(response).to have_http_status(:ok)
        expect(response.body.index("古いタグ")).to be < response.body.index("新しいタグ")
        expect(response.body).not_to include("他人のタグ")
      end

      it "一覧はテーブルで、操作の列が左端にある（#67 の完了条件）" do
        create(:tag, user: user, name: "Claude")

        get tags_path
        expect(response.body.scan(%r{<th[^>]*>([^<]+)</th>}).flatten).to eq %w[操作 タグ名]
        expect(response.body.index(">編集</a>")).to be < response.body.index(">Claude</span>")
      end

      it "タグが0件のときは案内の文を表示する" do
        get tags_path
        expect(response.body).to include("まだタグがありません")
      end

      it "ヘッダーにタグ画面へのリンクがある" do
        get videos_path
        expect(response.body).to include(%(href="#{tags_path}"))
      end
    end
  end

  describe "POST /tags" do
    context "ログインしていない場合" do
      it "追加せず、ログイン画面に移動する" do
        expect { post_tag("Claude") }.not_to change(Tag, :count)
        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログイン中の場合" do
      before { log_in(user) }

      it "タグを追加し、一覧にお知らせと名前を表示する（完了条件）" do
        expect { post_tag("　Claude ") }.to change(user.tags, :count).by(1)
        expect(response).to redirect_to(tags_path)
        follow_redirect!
        expect(response.body).to include("タグを追加しました")
        expect(user.tags.sole.name).to eq "Claude"
        expect(response.body).to include(">Claude</span>")
      end

      it "名前が空白だけなら追加せず、422 でエラーを表示する" do
        expect { post_tag("　") }.not_to change(Tag, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("タグ名を入力してください")
      end

      it "同じ名前のタグは追加できない（完了条件）" do
        create(:tag, user: user, name: "Claude")
        expect { post_tag("Claude") }.not_to change(Tag, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("このタグ名はすでに登録されています")
        expect(response.body).to include('value="Claude"')
      end

      it "31文字の名前は追加できない" do
        expect { post_tag("あ" * 31) }.not_to change(Tag, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("タグ名は30文字以内で入力してください")
      end
    end
  end

  describe "GET /tags/:id/edit" do
    let!(:tag) { create(:tag, user: user, name: "Claude") }

    context "ログインしていない場合" do
      it "ログイン画面に移動する" do
        get edit_tag_path(tag)
        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログイン中の場合" do
      before { log_in(user) }

      it "一覧の各行に変更画面へのリンクがある" do
        get tags_path
        expect(response.body).to include(%(href="#{edit_tag_path(tag)}"))
      end

      it "自分のタグの変更画面を、現在の名前を入れて表示する" do
        get edit_tag_path(tag)
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("現在の名前：Claude")
        expect(response.body).to include('value="Claude"')
        expect(response.body).to include('name="_method" value="patch"')
      end

      it "他人のタグは 404" do
        get edit_tag_path(create(:tag))
        expect(response).to have_http_status(:not_found)
      end

      it "存在しない ID は 404" do
        get edit_tag_path(0)
        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "PATCH /tags/:id" do
    let!(:tag) { create(:tag, user: user, name: "Claude") }

    def patch_tag(target, name)
      patch tag_path(target), params: { tag: { name: name } }
    end

    context "ログインしていない場合" do
      it "変更せず、ログイン画面に移動する" do
        patch_tag(tag, "Claude Code")
        expect(response).to redirect_to(new_session_path)
        expect(tag.reload.name).to eq "Claude"
      end
    end

    context "ログイン中の場合" do
      before { log_in(user) }

      it "名前を変更すると、一覧に反映される（完了条件）" do
        patch_tag(tag, "　Claude Code ")
        expect(response).to redirect_to(tags_path)
        expect(tag.reload.name).to eq "Claude Code"

        follow_redirect!
        expect(response.body).to include("タグ名を変更しました")
        expect(response.body).to include(">Claude Code</span>")
      end

      it "名前を変えずに保存しても成功する" do
        patch_tag(tag, "Claude")
        expect(response).to redirect_to(tags_path)
        expect(tag.reload.name).to eq "Claude"
      end

      it "他人のタグは 404 で、変更しない" do
        other = create(:tag, name: "他人のタグ")
        patch_tag(other, "変更後の名前")
        expect(response).to have_http_status(:not_found)
        expect(other.reload.name).to eq "他人のタグ"
      end

      it "名前が空白だけなら変更せず、422 でエラーを表示する" do
        patch_tag(tag, "　")
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("タグ名を入力してください")
        expect(response.body).to include("現在の名前：Claude")
        expect(tag.reload.name).to eq "Claude"
      end

      it "同じユーザーの別のタグと同じ名前には変更できない" do
        create(:tag, user: user, name: "Rails")
        patch_tag(tag, "Rails")
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("このタグ名はすでに登録されています")
        expect(response.body).to include("現在の名前：Claude")
        expect(response.body).to include('value="Rails"')
        expect(tag.reload.name).to eq "Claude"
      end

      it "31文字の名前には変更できない" do
        patch_tag(tag, "あ" * 31)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("タグ名は30文字以内で入力してください")
        expect(tag.reload.name).to eq "Claude"
      end

      it "タグ名を変更すると、動画の表示にも反映される（#26 の完了条件）" do
        video = create(:video, user: user)
        video.tags = [ tag ]

        patch_tag(tag, "Claude Code")
        get videos_path
        expect(video_cell(video, "タグ")).to eq "Claude Code"

        get video_path(video)
        expect(response.body).to include(">Claude Code</label>")
      end
    end
  end

  describe "DELETE /tags/:id" do
    let!(:tag) { create(:tag, user: user, name: "Claude") }

    context "ログインしていない場合" do
      it "削除せず、ログイン画面に移動する" do
        expect { delete tag_path(tag) }.not_to change(Tag, :count)
        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログイン中の場合" do
      before { log_in(user) }

      it "一覧の各行に確認ダイアログ付きの削除ボタンがある" do
        get tags_path
        expect(response.body).to include(%(action="#{tag_path(tag)}"))
        expect(response.body).to include('name="_method" value="delete"')
        expect(response.body).to include('data-turbo-confirm="タグ「Claude」を削除しますか？このタグは動画から外れます（動画は残ります）"')
      end

      it "自分のタグを削除すると、303 で一覧に移動し、一覧から消える" do
        expect { delete tag_path(tag) }.to change(user.tags, :count).by(-1)
        expect(response).to have_http_status(:see_other)
        expect(response).to redirect_to(tags_path)

        follow_redirect!
        expect(response.body).to include("タグを削除しました")
        expect(response.body).not_to include(">Claude</span>")
      end

      it "他人のタグは 404 で、削除しない" do
        other = create(:tag)
        expect { delete tag_path(other) }.not_to change(Tag, :count)
        expect(response).to have_http_status(:not_found)
      end

      it "存在しない ID は 404" do
        delete tag_path(0)
        expect(response).to have_http_status(:not_found)
      end

      it "動画に付いたタグを削除すると、動画からタグが外れ、動画は残る（#27 の完了条件）" do
        video = create(:video, user: user, title: "タグ付きの動画")
        video.tags = [ tag ]

        expect { delete tag_path(tag) }.to change(VideoTag, :count).by(-1).and change(Video, :count).by(0)
        expect(video.reload.tags).to be_empty

        get videos_path
        expect(response.body).to include("タグ付きの動画")
        expect(video_cell(video, "タグ")).to eq "なし"
      end
    end
  end
end

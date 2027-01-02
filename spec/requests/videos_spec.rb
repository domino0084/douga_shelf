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
                                         "2026/12/01")
        expect(video_cell(video, "カテゴリ")).to eq "AI"
      end

      it "カテゴリがなければ未分類、サムネイルがなければ No Image と表示する" do
        # 登録時はサムネイルが自動で入るので、登録後に空にする
        create(:video, user: user, category: nil).update!(thumbnail_url: nil)
        get videos_path
        expect(video_cell(user.videos.sole, "カテゴリ")).to eq "未分類"
        expect(video_cell(user.videos.sole, "サムネイル")).to eq "No Image"
      end

      it "一覧はテーブルで、詳細と削除のボタンの列が左端にある（#67 の完了条件）" do
        video = create(:video, user: user, title: "削除ボタンの動画")
        get videos_path

        headings = response.parsed_body.css("table.list-table th").map { |th| th.text.strip }
        expect(headings).to eq %w[操作 サムネイル タイトル・チャンネル カテゴリ タグ 登録日]
        expect(video_cell(video, "操作")).to eq "詳細 削除"
        expect(response.body).to include('data-turbo-confirm="動画「削除ボタンの動画」を削除しますか？"')
      end
    end

    context "ページ切り替え（ログイン中）" do
      before { log_in(user) }

      # 「ページ動画01」（一番古い）〜「ページ動画NN」（一番新しい）を作る
      def create_videos(count)
        1.upto(count) do |i|
          create(:video, user: user, title: format("ページ動画%02d", i), created_at: (count - i + 1).hours.ago)
        end
      end

      # 一覧に表示された動画の件数（各動画の <tr id="video_..."> を数える）
      def listed_count
        response.body.scan('<tr id="video_').size
      end

      it "21件のとき、1ページ目には新しい20件と全件数を表示し、一番古い動画は表示しない" do
        create_videos(21)
        get videos_path
        expect(listed_count).to eq 20
        expect(response.body).to include("全 21 件", "ページ動画21", "ページ動画02")
        expect(response.body).not_to include("ページ動画01")
      end

      it "21件のとき、2ページ目に切り替えると一番古い動画を表示する（完了条件）" do
        create_videos(21)
        get videos_path(page: 2)
        expect(listed_count).to eq 1
        expect(response.body).to include("全 21 件", "ページ動画01")
      end

      it "21件のとき、2ページ目へのリンクを表示する" do
        create_videos(21)
        get videos_path
        expect(response.body).to include('href="/videos?page=2"')
        expect(response.body).to include("次へ ›", "最後 »")
      end

      it "20件のとき、ページ切り替えのリンクを表示しない" do
        create_videos(20)
        get videos_path
        expect(listed_count).to eq 20
        expect(response.body).not_to include("?page=")
      end

      it "ページ番号が数字でなければ1ページ目を表示する" do
        create_videos(21)
        get videos_path(page: "abc")
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("ページ動画21")
        expect(response.body).not_to include("ページ動画01")
      end

      it "範囲外のページを指定すると1ページ目にリダイレクトする" do
        create_videos(21)
        get videos_path(page: 999)
        expect(response).to redirect_to(videos_path)
      end

      it "動画が0件で2ページ目を指定すると、1ページ目にリダイレクトして登録されていないことを表示する" do
        get videos_path(page: 2)
        expect(response).to redirect_to(videos_path)
        follow_redirect!
        expect(response.body).to include("まだ動画が登録されていません")
      end
    end

    context "絞り込み（ログイン中）" do
      before { log_in(user) }

      let(:ai) { create(:category, user: user, name: "AI") }
      let(:programming) { create(:category, user: user, name: "プログラミング") }
      let!(:claude) { create(:tag, user: user, name: "Claude") }
      let!(:rails) { create(:tag, user: user, name: "Rails") }
      let!(:beginner) { create(:tag, user: user, name: "入門") }
      let!(:ai_beginner) { create(:video, user: user, title: "AIの入門動画", category: ai, tags: [ beginner ]) }
      let!(:ai_claude) { create(:video, user: user, title: "AIのClaude動画", category: ai, tags: [ claude ]) }
      let!(:rails_beginner) { create(:video, user: user, title: "Railsの入門動画", category: programming, tags: [ claude, rails, beginner ]) }
      let!(:no_tag) { create(:video, user: user, title: "タグなしの動画") }

      # 一覧に表示された動画のタイトル（タイトルのリンクの文字）
      def listed_titles
        response.body.scan(%r{<a href="/videos/\d+">([^<]+)</a>}).flatten
      end

      it "条件がなければ全件を表示し、「全 N 件」で、解除のリンクは出ない" do
        get videos_path

        expect(listed_titles).to contain_exactly("AIの入門動画", "AIのClaude動画", "Railsの入門動画", "タグなしの動画")
        expect(response.body).to include("全 4 件")
        expect(response.body).not_to include("絞り込みを解除")
      end

      it "カテゴリだけで絞り込め、選んだカテゴリが選択欄に残る" do
        get videos_path(category_id: ai.id)

        expect(listed_titles).to contain_exactly("AIの入門動画", "AIのClaude動画")
        expect(response.body).to include("該当 2 件", "絞り込みを解除")
        expect(response.body).to include(%(<option selected="selected" value="#{ai.id}">AI</option>))
      end

      it "タグだけで絞り込め、選んだタグにチェックが残る" do
        get videos_path(tag_ids: [ beginner.id ])

        expect(listed_titles).to contain_exactly("AIの入門動画", "Railsの入門動画")
        expect(response.body).to include("該当 2 件")
        expect(response.body).to include(%(id="filter_tag_#{beginner.id}" value="#{beginner.id}" checked="checked"))
      end

      it "カテゴリ「AI」×タグ「入門」を指定すると、両方に一致する動画だけが表示される（完了条件）" do
        get videos_path(category_id: ai.id, tag_ids: [ "", beginner.id ])

        expect(listed_titles).to eq [ "AIの入門動画" ]
        expect(response.body).to include("該当 1 件")
      end

      it "タグを2つ選ぶと両方が付いた動画だけになり、その動画のタグはすべて表示される" do
        get videos_path(tag_ids: [ claude.id, beginner.id ])

        expect(listed_titles).to eq [ "Railsの入門動画" ]
        expect(video_cell(rails_beginner, "タグ")).to eq "Claude、Rails、入門"
      end

      it "一致する動画がなければ、条件に一致する動画がないことを表示する" do
        get videos_path(category_id: ai.id, tag_ids: [ rails.id ])

        expect(listed_titles).to be_empty
        expect(response.body).to include("条件に一致する動画はありません", "絞り込みを解除")
        expect(response.body).not_to include("まだ動画が登録されていません")
      end

      it "他のユーザーのカテゴリやタグを指定すると0件で、その名前も表示しない" do
        other_category = create(:category, name: "他人のカテゴリ")
        other_tag = create(:tag, name: "他人のタグ")

        get videos_path(category_id: other_category.id)
        expect(response.body).to include("条件に一致する動画はありません")
        get videos_path(tag_ids: [ other_tag.id ])
        expect(response.body).to include("条件に一致する動画はありません")
        expect(response.body).not_to include("他人のカテゴリ", "他人のタグ")
      end

      it "数字でないカテゴリは0件、形の違うタグの値は条件にしない" do
        get videos_path(category_id: "abc")
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("条件に一致する動画はありません")

        get videos_path(tag_ids: "abc")
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("全 4 件")
      end

      it "21件以上のとき、ページ切り替えのリンクに条件が残り、2ページ目も絞り込まれる" do
        20.times { create(:video, user: user, category: ai) }

        get videos_path(category_id: ai.id)
        expect(listed_titles.size).to eq 20
        expect(response.body).to include("該当 22 件", %(href="/videos?category_id=#{ai.id}&amp;page=2"))

        get videos_path(category_id: ai.id, page: 2)
        expect(listed_titles).to contain_exactly("AIの入門動画", "AIのClaude動画")
      end

      it "範囲外のページを指定すると、条件を残して1ページ目にリダイレクトする" do
        get videos_path(category_id: ai.id, tag_ids: [ beginner.id ], page: 9)

        expect(response).to redirect_to(videos_path(category_id: ai.id, tag_ids: [ beginner.id ]))
      end

      it "「未分類」を選ぶとカテゴリのない動画だけが表示され、選択欄に残る（#31 の完了条件）" do
        get videos_path(category_id: "none")

        expect(listed_titles).to eq [ "タグなしの動画" ]
        expect(response.body).to include("該当 1 件", "絞り込みを解除")
        expect(response.body).to include('<option selected="selected" value="none">未分類</option>')
      end

      it "カテゴリの選択欄は、すべて・自分のカテゴリ・未分類の順に並ぶ" do
        get videos_path

        options = response.body.scan(%r{<option[^>]*>([^<]+)</option>}).flatten
        expect(options).to eq [ "すべて", "AI", "プログラミング", "未分類" ]
      end

      it "「未分類」とキーワード・タグを同時に指定すると、すべてに一致する動画だけが表示される" do
        create(:video, user: user, title: "未分類の検索用動画", tags: [ beginner ])
        create(:video, user: user, title: "タグが違う検索用動画", tags: [ claude ])
        create(:video, user: user, title: "キーワードが違う動画", tags: [ beginner ])
        create(:video, user: user, title: "カテゴリがある検索用動画", category: ai, tags: [ beginner ])

        get videos_path(keyword: "検索用", category_id: "none", tag_ids: [ "", beginner.id ])
        expect(listed_titles).to eq [ "未分類の検索用動画" ]
      end

      it "「未分類」に一致する動画がなければ、条件に一致する動画がないことを表示する" do
        get videos_path(category_id: "none", tag_ids: [ beginner.id ])

        expect(listed_titles).to be_empty
        expect(response.body).to include("条件に一致する動画はありません", "絞り込みを解除")
      end

      it "「未分類」が21件以上のとき、ページを切り替えても条件が残り、範囲外なら1ページ目に戻る" do
        21.times { create(:video, user: user) }

        get videos_path(category_id: "none")
        expect(response.body).to include("該当 22 件", 'href="/videos?category_id=none&amp;page=2"')

        get videos_path(category_id: "none", page: 2)
        expect(listed_titles.size).to eq 2
        expect(listed_titles).to include("タグなしの動画")

        get videos_path(category_id: "none", page: 9)
        expect(response).to redirect_to(videos_path(category_id: "none"))
      end

      it "「未分類」を選んでも、他のユーザーの動画は表示しない" do
        create(:video, title: "他人の未分類の動画")

        get videos_path(category_id: "none")
        expect(listed_titles).to eq [ "タグなしの動画" ]
      end
    end

    context "キーワード検索（ログイン中）" do
      let(:ai) { create(:category, user: user, name: "AI") }
      let(:beginner) { create(:tag, user: user, name: "入門") }

      before do
        create(:video, user: user, title: "環境構築の動画", memo: "検索用のメモ", category: ai, tags: [ beginner ])
        create(:video, user: user, title: "検索用のタイトル", memo: nil)
        create(:video, user: user, title: "関係のない動画", memo: nil)
        log_in(user)
      end

      # 一覧に表示されている動画のタイトル
      def listed_titles
        response.body.scan(%r{<a href="/videos/\d+">([^<]+)</a>}).flatten
      end

      it "備考にだけ含まれる言葉でも見つかり、入力した言葉が欄に残る" do
        get videos_path(keyword: "検索用のメモ")
        expect(listed_titles).to eq([ "環境構築の動画" ])
        expect(response.body).to include("該当 1 件", "絞り込みを解除", 'value="検索用のメモ"')
      end

      it "タイトルと備考のどちらに含まれる動画も表示する" do
        get videos_path(keyword: "検索用")
        expect(listed_titles).to contain_exactly("環境構築の動画", "検索用のタイトル")
      end

      it "カテゴリ・タグの絞り込みと同時に指定できる" do
        get videos_path(keyword: "検索用", category_id: ai.id, tag_ids: [ "", beginner.id ])
        expect(listed_titles).to eq([ "環境構築の動画" ])
      end

      it "全角の空白で区切っても、すべての語を含む動画だけを表示する" do
        get videos_path(keyword: "環境　検索用")
        expect(listed_titles).to eq([ "環境構築の動画" ])
        expect(response.body).to include('value="環境 検索用"')
      end

      it "一致する動画がなければ、そのことを表示する" do
        get videos_path(keyword: "見つからない言葉")
        expect(response.body).to include("条件に一致する動画はありません。")
        expect(response.body).not_to include("まだ動画が登録されていません")
      end

      it "% だけを入力しても全件にはならない" do
        get videos_path(keyword: "%")
        expect(listed_titles).to be_empty
      end

      it "空白だけなら絞り込まない" do
        get videos_path(keyword: " 　 ")
        expect(response.body).to include("全 3 件")
        expect(response.body).not_to include("絞り込みを解除")
      end

      it "形の違う値（配列）は条件にしない" do
        get videos_path(keyword: [ "検索用" ])
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("全 3 件")
      end

      it "他人の動画は表示しない" do
        create(:video, user: create(:user), title: "検索用の他人の動画")
        get videos_path(keyword: "検索用")
        expect(listed_titles).to contain_exactly("環境構築の動画", "検索用のタイトル")
      end

      it "ページを切り替えてもキーワードが残る" do
        22.times { |i| create(:video, user: user, title: format("ページ動画%02d", i + 1)) }
        get videos_path(keyword: "ページ動画")
        page2_path = videos_path(keyword: "ページ動画", page: 2)
        expect(response.body).to include("該当 22 件", %(href="#{ERB::Util.html_escape(page2_path)}"))

        get page2_path
        expect(listed_titles.size).to eq(2)
        expect(response.body).to include("該当 22 件", 'value="ページ動画"')
      end

      it "範囲外のページを指定すると、キーワードを残して1ページ目にリダイレクトする" do
        get videos_path(keyword: "検索用", page: 9)
        expect(response).to redirect_to(videos_path(keyword: "検索用"))
      end
    end
  end

  describe "POST /videos" do
    let(:url) { "https://youtu.be/jOorxsNGCro?si=abcdef" }

    def post_video(url, extra_params = {})
      post videos_path, params: { video: { url: url }.merge(extra_params) }
    end

    let(:oembed_body) do
      { title: "oEmbed のタイトル", author_name: "oEmbed のチャンネル", thumbnail_url: "https://i.ytimg.com/vi/jOorxsNGCro/mqdefault.jpg" }
    end

    # url の動画（jOorxsNGCro）への oEmbed の問い合わせ
    def stub_oembed
      stub_request(:get, "https://www.youtube.com/oembed").with(query: { url: "https://www.youtube.com/watch?v=jOorxsNGCro", format: "json" })
    end

    context "ログインしていない場合" do
      it "登録せずにログイン画面にリダイレクトする" do
        expect { post_video(url) }.not_to change(Video, :count)
        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログイン中の場合" do
      before { log_in(user) }
      before { stub_oembed.to_return(status: 200, body: oembed_body.to_json, headers: { "Content-Type" => "application/json" }) }

      it "URL を貼って登録すると一覧に表示される（完了条件）" do
        expect { post_video(url) }.to change(user.videos, :count).by(1)
        expect(response).to redirect_to(videos_path)
        follow_redirect!
        expect(response.body).to include("動画を登録しました", "oEmbed のタイトル")
      end

      it "URL が空なら登録せずにエラーを表示する" do
        expect { post_video("") }.not_to change(Video, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("URL を入力してください")
      end

      it "YouTube の動画 URL でなければ登録せずに、入力した URL を残してエラーを表示する" do
        expect { post_video("https://example.com/") }.not_to change(Video, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("YouTube の動画 URL を入力してください", 'value="https://example.com/"')
      end

      it "形式が違う同じ動画の URL を登録しようとするとエラーを表示する（完了条件）" do
        user.videos.create!(url: "https://www.youtube.com/watch?v=jOorxsNGCro&t=30s")
        expect { post_video(url) }.not_to change(Video, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("この動画はすでに登録されています")
      end

      it "他のユーザーが登録済みの動画でも登録できる" do
        create(:user).videos.create!(url: url)
        expect { post_video(url) }.to change(user.videos, :count).by(1)
      end

      it "他のユーザーの user_id を送っても、自分の動画として登録される" do
        other_user = create(:user)
        expect { post_video(url, user_id: other_user.id) }.to change(user.videos, :count).by(1)
        expect(other_user.videos).to be_empty
      end

      it "oEmbed で取得したタイトル・チャンネル名・サムネイルを保存する（完了条件）" do
        post_video(url)
        video = user.videos.sole
        expect(video).to have_attributes(title: "oEmbed のタイトル", channel_name: "oEmbed のチャンネル", thumbnail_url: "https://i.ytimg.com/vi/jOorxsNGCro/mqdefault.jpg")
        follow_redirect!
        expect(response.body).to include("oEmbed のタイトル", "oEmbed のチャンネル", "mqdefault.jpg")
        expect(response.body).not_to include("動画の情報を取得できなかった")
      end

      it "存在しない動画の URL でも、URL をタイトルにして登録し、お知らせを出す（完了条件）" do
        stub_oembed.to_return(status: 404, body: "Not Found")
        expect { post_video(url) }.to change(user.videos, :count).by(1)
        expect(user.videos.sole).to have_attributes(title: url, channel_name: nil, thumbnail_url: "https://i.ytimg.com/vi/jOorxsNGCro/hqdefault.jpg")
        follow_redirect!
        expect(response.body).to include("動画の情報を取得できなかったため、タイトルは URL にしました")
      end

      it "oEmbed がタイムアウトしても、URL をタイトルにして登録する" do
        stub_oembed.to_timeout
        expect { post_video(url) }.to change(user.videos, :count).by(1)
        expect(user.videos.sole.title).to eq url
      end

      it "すでに登録済みの動画なら oEmbed を呼ばない" do
        user.videos.create!(url: url)
        post_video(url)
        expect(a_request(:get, %r{\Ahttps://www\.youtube\.com/oembed})).not_to have_been_made
      end

      it "YouTube の動画 URL でなければ oEmbed を呼ばない" do
        post_video("https://example.com/")
        expect(a_request(:get, %r{\Ahttps://www\.youtube\.com/oembed})).not_to have_been_made
      end
    end
  end

  describe "GET /videos/:id" do
    let!(:video) { create(:video, user: user, title: "自分の動画", channel_name: "自分のチャンネル", memo: "自分の備考") }
    let!(:other_video) { create(:video, title: "見えてはいけない動画") }

    context "ログインしていない場合" do
      it "ログイン画面にリダイレクトする" do
        get video_path(video)
        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログイン中の場合" do
      before { log_in(user) }

      it "自分の動画の詳細と編集フォームを表示する" do
        get video_path(video)

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("動画の詳細", "自分のチャンネル", "自分の備考", 'value="自分の動画"')
        expect(response.body).to include("https://www.youtube.com/watch?v=#{video.youtube_video_id}")
      end

      it "他のユーザーの動画は 404 になる（完了条件）" do
        get video_path(other_video)

        expect(response).to have_http_status(:not_found)
      end

      it "一覧のタイトルから詳細画面へ移動できる" do
        get videos_path

        expect(response.body).to include(%(href="#{video_path(video)}"))
      end
    end
  end

  describe "PATCH /videos/:id" do
    let!(:video) { create(:video, user: user, title: "元のタイトル", memo: nil) }
    let!(:other_video) { create(:video, title: "他人のタイトル") }

    def patch_video(target, attrs)
      patch video_path(target), params: { video: attrs }
    end

    context "ログインしていない場合" do
      it "更新せずにログイン画面にリダイレクトする" do
        patch_video(video, title: "変更後のタイトル")

        expect(response).to redirect_to(new_session_path)
        expect(video.reload.title).to eq "元のタイトル"
      end
    end

    context "ログイン中の場合" do
      before { log_in(user) }

      it "タイトルと備考を変更して保存できる（完了条件）" do
        patch_video(video, title: "変更後のタイトル", memo: "変更後の備考")

        expect(response).to redirect_to(video_path(video))
        expect(video.reload).to have_attributes(title: "変更後のタイトル", memo: "変更後の備考")
        follow_redirect!
        expect(response.body).to include("動画を更新しました", 'value="変更後のタイトル"', "変更後の備考")
      end

      it "タイトルが空なら 422 で詳細画面を再表示し、保存しない" do
        patch_video(video, title: "", memo: "変更後の備考")

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("タイトルを入力してください")
        expect(video.reload).to have_attributes(title: "元のタイトル", memo: nil)
      end

      it "タイトル・備考以外の項目は変更されない" do
        original = video.attributes.slice("url", "youtube_video_id", "channel_name", "thumbnail_url")
        patch_video(video, title: "変更後のタイトル", url: "https://www.youtube.com/watch?v=xxxxxxxxxxx", youtube_video_id: "xxxxxxxxxxx", channel_name: "変更後のチャンネル", thumbnail_url: "https://example.com/a.jpg")

        expect(video.reload.title).to eq "変更後のタイトル"
        expect(video.attributes.slice("url", "youtube_video_id", "channel_name", "thumbnail_url")).to eq original
      end

      it "他のユーザーの動画は 404 になり、更新されない" do
        patch_video(other_video, title: "書き換え")

        expect(response).to have_http_status(:not_found)
        expect(other_video.reload.title).to eq "他人のタイトル"
      end

      it "カテゴリが0件なら、選択欄は未分類だけで、カテゴリ画面へのリンクが出る" do
        get video_path(video)

        expect(response.body.scan("<option").size).to eq 1
        expect(response.body).to include('<option selected="selected" value="">未分類</option>', %(<a href="#{categories_path}">カテゴリ画面</a>で追加できます))
      end

      context "カテゴリがある場合" do
        let!(:category) { create(:category, user: user, name: "AI") }
        let!(:other_category) { create(:category, name: "他人のカテゴリ") }

        it "選択欄に未分類と自分のカテゴリだけが出る" do
          create(:category, user: user, name: "健康")
          get video_path(video)

          expect(response.body.scan("<option").size).to eq 3
          expect(response.body).to include('<option selected="selected" value="">未分類</option>', %(<option value="#{category.id}">AI</option>), ">健康</option>")
          options = response.body.scan(%r{<option[^>]*>([^<]+)</option>}).flatten
          expect(options).to eq [ "AI", "健康", "未分類" ]
          expect(response.body).not_to include("他人のカテゴリ", "カテゴリ画面</a>で追加できます")
        end

        it "カテゴリを設定すると、一覧にカテゴリ名が表示される（完了条件）" do
          patch_video(video, category_id: category.id)

          expect(response).to redirect_to(video_path(video))
          expect(video.reload.category).to eq category
          follow_redirect!
          expect(response.body).to include("動画を更新しました", %(<option selected="selected" value="#{category.id}">AI</option>))

          get videos_path
          expect(video_cell(video, "カテゴリ")).to eq "AI"
        end

        it "「未分類」を選ぶとカテゴリが外れる（完了条件）" do
          video.update!(category: category)
          patch_video(video, category_id: "")

          expect(response).to redirect_to(video_path(video))
          expect(video.reload.category_id).to be_nil

          get videos_path
          expect(video_cell(video, "カテゴリ")).to eq "未分類"
        end

        it "他のユーザーのカテゴリは 422 になり、設定されない" do
          patch_video(video, category_id: other_category.id)

          expect(response).to have_http_status(:unprocessable_content)
          expect(response.body).to include("選択したカテゴリは設定できません")
          expect(response.body).not_to include("他人のカテゴリ")
          expect(video.reload.category_id).to be_nil
        end

        it "存在しないカテゴリの ID は 422 になり、設定されない" do
          patch_video(video, category_id: 0)

          expect(response).to have_http_status(:unprocessable_content)
          expect(response.body).to include("選択したカテゴリは設定できません")
          expect(response.body).to include('<option selected="selected" value="">未分類</option>')
          expect(video.reload.category_id).to be_nil
        end
      end

      it "タグが0件なら、チェックボックスはなく、タグ画面へのリンクが出る" do
        get video_path(video)

        expect(response.body).not_to include('type="checkbox"')
        expect(response.body).to include(%(<a href="#{tags_path}">タグ画面</a>で追加できます))
      end

      context "タグがある場合" do
        let!(:claude) { create(:tag, user: user, name: "Claude") }
        let!(:rails) { create(:tag, user: user, name: "Rails") }
        let!(:other_tag) { create(:tag, name: "他人のタグ") }

        it "チェックボックスに自分のタグだけが作成順に出る" do
          get video_path(video)

          expect(response.body.scan('type="checkbox"').size).to eq 2
          expect(response.body.index(">Claude</label>")).to be < response.body.index(">Rails</label>")
          expect(response.body).not_to include("他人のタグ", "タグ画面</a>で追加できます")
        end

        it "複数のタグを付けて保存すると、一覧にタグが表示される（完了条件）" do
          patch_video(video, tag_ids: [ "", claude.id, rails.id ])

          expect(response).to redirect_to(video_path(video))
          expect(video.reload.tags).to eq [ claude, rails ]
          follow_redirect!
          expect(response.body.scan('checked="checked"').size).to eq 2

          get videos_path
          expect(video_cell(video, "タグ")).to eq "Claude、Rails"
        end

        it "タグを外して保存すると、一覧からも消える（完了条件）" do
          video.tags = [ claude, rails ]
          patch_video(video, tag_ids: [ "" ])

          expect(response).to redirect_to(video_path(video))
          expect(video.reload.tags).to be_empty

          get videos_path
          expect(video_cell(video, "タグ")).to eq "なし"
        end

        it "他のユーザーのタグは 422 になり、付け替えも取り消される" do
          video.tags = [ claude ]
          patch_video(video, tag_ids: [ "", other_tag.id ])

          expect(response).to have_http_status(:unprocessable_content)
          expect(response.body).to include("選択したタグは設定できません")
          expect(response.body).not_to include("他人のタグ")
          expect(video.reload.tags).to eq [ claude ]
        end

        it "存在しないタグの ID は 404 で、タグは変わらない" do
          video.tags = [ claude ]
          patch_video(video, tag_ids: [ "", 0 ])

          expect(response).to have_http_status(:not_found)
          expect(video.reload.tags).to eq [ claude ]
        end
      end
    end
  end

  describe "DELETE /videos/:id" do
    let!(:video) { create(:video, user: user) }
    let!(:other_video) { create(:video) }

    context "ログインしていない場合" do
      it "削除せず、ログイン画面に移動する" do
        expect { delete video_path(video) }.not_to change(Video, :count)
        expect(response).to redirect_to(new_session_path)
      end
    end

    context "ログイン中の場合" do
      before { log_in(user) }

      it "詳細画面に確認ダイアログ付きの削除ボタンがある" do
        get video_path(video)
        expect(response.body).to include("この動画を削除する")
        expect(response.body).to include('name="_method" value="delete"')
        expect(response.body).to include('data-turbo-confirm="この動画を削除しますか？"')
      end

      it "自分の動画を削除し、303 で一覧画面に移動してお知らせを表示する" do
        expect { delete video_path(video) }.to change(user.videos, :count).by(-1)
        expect(response).to have_http_status(:see_other)
        expect(response).to redirect_to(videos_path)
        follow_redirect!
        expect(response.body).to include("動画を削除しました")
        expect(response.body).not_to include(%(href="#{video_path(video)}"))
      end

      it "他のユーザーの動画は 404 で、削除しない" do
        expect { delete video_path(other_video) }.not_to change(Video, :count)
        expect(response).to have_http_status(:not_found)
      end

      it "存在しない ID は 404 になる" do
        expect { delete video_path(0) }.not_to change(Video, :count)
        expect(response).to have_http_status(:not_found)
      end

      it "一覧の削除ボタンは、絞り込みの条件とページを一緒に送る" do
        tag = create(:tag, user: user)
        create_list(:video, 21, user: user, title: "条件付きの動画", tags: [ tag ])
        get videos_path(keyword: "条件付き", category_id: "none", tag_ids: [ "", tag.id ], page: 2)

        fields = response.parsed_body.css("table.list-table form input[type=hidden]").to_h { |input| [ input["name"], input["value"] ] }
        expect(fields).to include("keyword" => "条件付き", "category_id" => "none", "tag_ids[]" => tag.id.to_s, "page" => "2")
      end

      it "一覧から削除すると、絞り込みの条件とページを保って一覧に戻る" do
        create_list(:video, 21, user: user)
        delete video_path(video), params: { category_id: "none", page: 2 }

        expect(response).to redirect_to(videos_path(category_id: "none", page: 2))
        follow_redirect!
        expect(response.body).to include("動画を削除しました", "該当 21 件")
      end

      it "最後のページの動画がなくなると、条件を残して1ページ目に戻り、お知らせも表示する" do
        create_list(:video, 20, user: user)
        delete video_path(video), params: { category_id: "none", page: 2 }
        follow_redirect!

        expect(response).to redirect_to(videos_path(category_id: "none"))
        follow_redirect!
        expect(response.body).to include("動画を削除しました", "該当 20 件")
      end
    end
  end
end

class VideosController < ApplicationController
  before_action :set_video, only: %i[show update destroy]
  helper_method :list_params

  def index
    @video = Video.new
    set_videos
    set_choices
    return unless params[:page].present? && @videos.out_of_range?

    flash.keep # 最後のページの動画を全部削除したときも、移動先でお知らせを表示する（#67）
    redirect_to videos_path(@filter.to_params)
  end

  def show
    set_choices
  end

  def create
    @video = Current.user.videos.build(video_params)
    oembed_fetched = @video.fetch_oembed

    if @video.save
      redirect_to videos_path, notice: oembed_fetched ? "動画を登録しました" : "動画を登録しました（動画の情報を取得できなかったため、タイトルは URL にしました）"
    else
      set_videos
      set_choices
      render :index, status: :unprocessable_content
    end
  end

  def update
    if @video.update(video_update_params)
      redirect_to video_path(@video), notice: "動画を更新しました"
    else
      set_choices
      render :show, status: :unprocessable_content
    end
  end

  # 一覧から削除したときは、絞り込みの条件とページを保って一覧に戻る（#67）。詳細画面からは条件が送られないので、ふつうの一覧に戻る
  def destroy
    set_filter
    @video.destroy!
    redirect_to videos_path(list_params), notice: "動画を削除しました", status: :see_other
  end

  private

  # 自分の動画の中からだけ探す（他人の動画・存在しない ID は 404 になる）
  def set_video
    @video = Current.user.videos.find(params[:id])
  end

  # 一覧の動画（絞り込みの条件があれば絞り込む。他人のカテゴリ・タグの ID は0件になる）
  def set_videos
    set_filter
    @videos = @filter.apply(Current.user.videos).recent.includes(:category, :tags).page(params[:page])
  end

  def set_filter
    @filter = VideoFilter.new(params)
  end

  # 今の一覧に戻るための、絞り込みの条件とページ
  def list_params
    page = params.slice(:page).permit(:page)[:page].presence
    @filter.to_params.merge(page: page).compact
  end

  # カテゴリとタグの選択肢（詳細画面と、一覧の絞り込み。自分のものだけを作成順で）
  def set_choices
    @categories = Current.user.categories.oldest_first
    @tags = Current.user.tags.oldest_first
  end

  def video_params
    params.expect(video: %i[url])
  end

  def video_update_params
    params.expect(video: [ :title, :memo, :category_id, tag_ids: [] ])
  end
end

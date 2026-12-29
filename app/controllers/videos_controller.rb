class VideosController < ApplicationController
  before_action :set_video, only: %i[show update destroy]
  helper_method :filter_params

  def index
    @video = Video.new
    set_videos
    set_categories
    set_tags
    return unless params[:page].present? && @videos.out_of_range?

    flash.keep # 最後のページの動画を全部削除したときも、移動先でお知らせを表示する（#67）
    redirect_to videos_path(filter_params)
  end

  def show
    set_categories
    set_tags
  end

  def create
    @video = Current.user.videos.build(video_params)
    oembed_fetched = @video.fetch_oembed

    if @video.save
      redirect_to videos_path, notice: oembed_fetched ? "動画を登録しました" : "動画を登録しました（動画の情報を取得できなかったため、タイトルは URL にしました）"
    else
      set_videos
      set_categories
      set_tags
      render :index, status: :unprocessable_content
    end
  end

  def update
    if @video.update(video_update_params)
      redirect_to video_path(@video), notice: "動画を更新しました"
    else
      set_categories
      set_tags
      render :show, status: :unprocessable_content
    end
  end

  # 一覧から削除したときは、絞り込みの条件とページを保って一覧に戻る（#67）。詳細画面からは条件が送られないので、ふつうの一覧に戻る
  def destroy
    set_filter
    @video.destroy!
    redirect_to videos_path(filter_params.merge(page: @page).compact), notice: "動画を削除しました", status: :see_other
  end

  private

  # 自分の動画の中からだけ探す（他人の動画・存在しない ID は 404 になる）
  def set_video
    @video = Current.user.videos.find(params[:id])
  end

  # 一覧の動画（絞り込みの条件があれば絞り込む。他人のカテゴリ・タグの ID は0件になる）
  def set_videos
    set_filter
    @videos = Current.user.videos.with_keyword(@keyword).with_category(@category_id).with_all_tags(@tag_ids).recent.includes(:category, :tags).page(params[:page])
  end

  # 絞り込みの条件（URL のパラメーター）。形の違う値（配列のカテゴリなど）は取り除く
  def set_filter
    filter = params.slice(:keyword, :category_id, :tag_ids, :page).permit(:keyword, :category_id, :page, tag_ids: [])
    @keyword = filter[:keyword].to_s.squish.presence
    @category_id = filter[:category_id].presence
    @tag_ids = Array(filter[:tag_ids]).compact_blank
    @page = filter[:page].presence
    @filtering = @keyword.present? || @category_id.present? || @tag_ids.any?
  end

  # 一覧の URL に付ける絞り込みの条件（指定のないものは除く）
  def filter_params
    { keyword: @keyword, category_id: @category_id, tag_ids: @tag_ids.presence }.compact
  end

  # カテゴリの選択肢（詳細画面と、一覧の絞り込み。自分のカテゴリだけを作成順で）
  def set_categories
    @categories = Current.user.categories.oldest_first
  end

  # タグの選択肢（詳細画面と、一覧の絞り込み。自分のタグだけを作成順で）
  def set_tags
    @tags = Current.user.tags.oldest_first
  end

  def video_params
    params.expect(video: %i[url])
  end

  def video_update_params
    params.expect(video: [ :title, :memo, :category_id, tag_ids: [] ])
  end
end

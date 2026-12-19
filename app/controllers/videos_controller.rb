class VideosController < ApplicationController
  before_action :set_video, only: %i[show update destroy]

  def index
    @video = Video.new
    set_videos
    redirect_to videos_path if params[:page].present? && @videos.out_of_range?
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

  def destroy
    @video.destroy!
    redirect_to videos_path, notice: "動画を削除しました", status: :see_other
  end

  private

  # 自分の動画の中からだけ探す（他人の動画・存在しない ID は 404 になる）
  def set_video
    @video = Current.user.videos.find(params[:id])
  end

  def set_videos
    @videos = Current.user.videos.recent.includes(:category, :tags).page(params[:page])
  end

  # 詳細画面のカテゴリの選択肢（自分のカテゴリだけを作成順で）
  def set_categories
    @categories = Current.user.categories.oldest_first
  end

  # 詳細画面のタグの選択肢（自分のタグだけを作成順で）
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

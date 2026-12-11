class VideosController < ApplicationController
  def index
    @video = Video.new
    set_videos
    redirect_to videos_path if params[:page].present? && @videos.out_of_range?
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

  private

  def set_videos
    @videos = Current.user.videos.recent.includes(:category).page(params[:page])
  end

  def video_params
    params.expect(video: %i[url])
  end
end

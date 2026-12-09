class VideosController < ApplicationController
  def index
    @video = Video.new
    set_videos
    redirect_to videos_path if params[:page].present? && @videos.out_of_range?
  end

  def create
    @video = Current.user.videos.build(video_params)

    if @video.save
      redirect_to videos_path, notice: "動画を登録しました"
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

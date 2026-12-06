class VideosController < ApplicationController
  def index
    @videos = Current.user.videos.recent.includes(:category)
  end
end

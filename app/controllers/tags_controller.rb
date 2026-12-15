class TagsController < ApplicationController
  def index
    @tag = Tag.new
    set_tags
  end

  def create
    @tag = Current.user.tags.build(tag_params)

    if @tag.save
      redirect_to tags_path, notice: "タグを追加しました"
    else
      set_tags
      render :index, status: :unprocessable_content
    end
  end

  private

  # 自分のタグだけを、作成順（古い順）で表示する
  def set_tags
    @tags = Current.user.tags.oldest_first
  end

  def tag_params
    params.expect(tag: %i[name])
  end
end

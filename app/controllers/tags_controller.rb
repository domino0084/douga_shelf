class TagsController < ApplicationController
  before_action :set_tag, only: %i[edit update destroy]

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

  def edit
  end

  def update
    if @tag.update(tag_params)
      redirect_to tags_path, notice: "タグ名を変更しました"
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @tag.destroy!
    redirect_to tags_path, notice: "タグを削除しました", status: :see_other
  end

  private

  # 自分のタグの中から探す（他人のタグや存在しない ID は 404 になる）
  def set_tag
    @tag = Current.user.tags.find(params[:id])
  end

  # 自分のタグだけを、作成順（古い順）で表示する
  def set_tags
    @tags = Current.user.tags.oldest_first
  end

  def tag_params
    params.expect(tag: %i[name])
  end
end

class CategoriesController < ApplicationController
  before_action :set_category, only: %i[edit update destroy]

  def index
    @category = Category.new
    set_categories
  end

  def edit
  end

  def create
    @category = Current.user.categories.build(category_params)

    if @category.save
      redirect_to categories_path, notice: "カテゴリを追加しました"
    else
      set_categories
      render :index, status: :unprocessable_content
    end
  end

  def update
    if @category.update(category_params)
      redirect_to categories_path, notice: "カテゴリ名を変更しました"
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @category.destroy!
    redirect_to categories_path, notice: "カテゴリを削除しました", status: :see_other
  end

  private

  # 自分のカテゴリの中からだけ探す（他人のカテゴリ・存在しない ID は 404 になる）
  def set_category
    @category = Current.user.categories.find(params[:id])
  end

  # 自分のカテゴリだけを、作成順（古い順）で表示する
  def set_categories
    @categories = Current.user.categories.oldest_first
  end

  def category_params
    params.expect(category: %i[name])
  end
end

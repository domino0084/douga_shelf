class CategoriesController < ApplicationController
  def index
    @category = Category.new
    set_categories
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

  private

  # 自分のカテゴリだけを、作成順（古い順）で表示する
  def set_categories
    @categories = Current.user.categories.oldest_first
  end

  def category_params
    params.expect(category: %i[name])
  end
end

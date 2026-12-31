# 動画一覧の絞り込みの条件（URL のパラメーター）。形の違う値（配列のカテゴリなど）は取り除く
class VideoFilter
  attr_reader :keyword, :category_id, :tag_ids

  def initialize(params)
    filter = params.slice(:keyword, :category_id, :tag_ids).permit(:keyword, :category_id, tag_ids: [])
    @keyword = filter[:keyword].to_s.squish.presence
    @category_id = filter[:category_id].presence
    @tag_ids = Array(filter[:tag_ids]).compact_blank
  end

  # 条件が1つでも指定されているか
  def active?
    to_params.any?
  end

  # 渡された動画を、条件で絞り込む
  def apply(videos)
    videos.with_keyword(keyword).with_category(category_id).with_all_tags(tag_ids)
  end

  # 一覧の URL に付ける条件（指定のないものは除く）
  def to_params
    { keyword: keyword, category_id: category_id, tag_ids: tag_ids.presence }.compact
  end
end

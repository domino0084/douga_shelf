class CreateVideos < ActiveRecord::Migration[8.1]
  def change
    create_table :videos do |t|
      t.references :user, null: false, foreign_key: true
      t.references :category, foreign_key: true
      t.string :url, null: false
      t.string :youtube_video_id, null: false
      t.string :title, null: false
      t.string :channel_name
      t.string :thumbnail_url
      t.text :memo

      t.timestamps
      t.index %i[user_id youtube_video_id], unique: true
    end
  end
end

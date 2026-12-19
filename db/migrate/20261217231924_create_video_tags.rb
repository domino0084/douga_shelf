class CreateVideoTags < ActiveRecord::Migration[8.1]
  def change
    create_table :video_tags do |t|
      t.references :video, null: false, foreign_key: true, index: false
      t.references :tag, null: false, foreign_key: true

      t.timestamps
      t.index %i[video_id tag_id], unique: true
    end
  end
end

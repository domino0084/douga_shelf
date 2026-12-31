require "rails_helper"

RSpec.describe YoutubeUrl do
  describe ".extract_id" do
    context "YouTube の動画 URL の場合" do
      [
        "https://www.youtube.com/watch?v=jOorxsNGCro",
        "https://www.youtube.com/watch?v=jOorxsNGCro&t=120s",
        "https://www.youtube.com/watch?list=PLxxxx&v=jOorxsNGCro",
        "https://youtu.be/jOorxsNGCro",
        "https://youtu.be/jOorxsNGCro?si=abcdef",
        "https://www.youtube.com/shorts/jOorxsNGCro",
        "https://m.youtube.com/watch?v=jOorxsNGCro",
        "http://youtube.com/watch?v=jOorxsNGCro",
        "https://www.youtube.com/embed/jOorxsNGCro",
        "https://www.youtube.com/live/jOorxsNGCro?feature=share",
        "  https://www.youtube.com/watch?v=jOorxsNGCro  "
      ].each do |url|
        it "#{url.inspect} から動画ID を取り出す" do
          expect(described_class.extract_id(url)).to eq "jOorxsNGCro"
        end
      end
    end

    context "動画ID を取り出せない場合" do
      [
        nil,
        "",
        "あいう",
        "javascript:alert(1)",
        "youtube.com/watch?v=jOorxsNGCro",
        "https://example.com/watch?v=jOorxsNGCro",
        "https://youtube.com.example.com/watch?v=jOorxsNGCro",
        "https://www.youtube.com/@channel",
        "https://www.youtube.com/playlist?list=PLxxxx",
        "https://www.youtube.com/watch?v=short",
        "https://www.youtube.com/watch",
        "https://youtu.be/"
      ].each do |url|
        it "#{url.inspect} は nil を返す" do
          expect(described_class.extract_id(url)).to be_nil
        end
      end
    end
  end
end

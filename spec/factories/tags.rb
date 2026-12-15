FactoryBot.define do
  factory :tag do
    user
    sequence(:name) { |n| "タグ#{n}" }
  end
end

# frozen_string_literal: true

require_relative "lib/lib_data_mapping/version"

Gem::Specification.new do |spec|
  spec.name = "lib_data_mapping"
  spec.version = LibDataMapping::VERSION
  spec.authors = ["Ohm Kao"]
  spec.email = ["ohm.kao@gmail.com"]

  spec.summary = "宣告式 Hash 資料對應轉換 mixin — 以 CONST 對應表批次轉換 src Hash 為新 Hash"
  spec.description = <<~DESC
    LibDataMapping 為資料轉換常見場景（API 回傳 → DB 欄位、外部格式 → 內部格式）
    提供宣告式 mapping：以 Hash 常數定義「目標 key ← 來源取法」，支援 Symbol 直取、
    Proc 自訂、self_mapping_of_* 方法呼叫、Array dig、:nil/:pass 跳過。
    搭配 collect_data_mapping 批次處理、before / after hook 與 block。
  DESC
  spec.homepage = "https://github.com/ohmkao/lib_data_mapping"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"

  spec.files = Dir[
    "lib/**/*",
    "README.md",
    "LICENSE",
    "CHANGELOG.md"
  ]
  spec.require_paths = ["lib"]

  # Runtime 依賴
  spec.add_dependency "activesupport", ">= 6.0"

  # Peer dependency：lib_type_caller 需由使用者在 Gemfile 直接加上
  # （github tag 來源的 gem 無法在 gemspec 中聲明依賴，詳見 README）

  spec.add_development_dependency "rspec", "~> 3.13"
end

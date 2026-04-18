# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-04-19

### Added
- `data_mapping(src, set_map, opts = {})` — 依 `set_map` 對應表將 src Hash 轉換為新 Hash
  - Symbol value → `type_caller` 解析（支援 `:field` / `:self_mapping_of_*` / `:@var`）
  - Proc value → 直接呼叫，可選 `ext_info` 參數
  - String / Integer / 其他直接值 → assign
  - Array value → 深層 `dig` 取值
  - `:nil` / `:pass` value → 跳過此項
- `collect_data_mapping(src_arr, set_map, opts = {}, &block)` — 批次套用 `data_mapping`
  - `opts[:before]` / `opts[:after]`：Symbol（對每項 `send`）或 Proc（對每項 call）
  - `opts[:regex]`：覆寫 `self_mapping_of_*` 的預設 regex
  - `opts[:ext_info]`：傳給 Proc value 的附加資訊
  - `block { |hsh, src| ... }`：每筆轉換後的 after-each hook
  - 非 Array 輸入會自動 `[src]` 包裝
- `data_arr_handler(src, handle_proc)` — `nil` 直返、`Proc` call、`Symbol` 對每項 `send`
- RSpec 測試覆蓋（19 examples）

### Changed（相較於原 v6 實作）
- 移除對 `LibToolPatch::PROC_TO_ARRAY` 的依賴，原本的
  `src_arr = LibToolPatch::PROC_TO_ARRAY.call(src_arr)` 內聯為
  `src_arr = src_arr.is_a?(Array) ? src_arr : [src_arr]`，行為 100% 等價。
  LibToolPatch 目前尚未 gem 化（無 spec），此調整避免引入不必要的 peer dep。

### Dependencies
- **Runtime**：`activesupport >= 6.0`（使用 `Object#in?`）
- **Peer dependency**（需使用者在 Gemfile 直接 github 安裝）：
  - [`lib_type_caller`](https://github.com/ohmkao/lib_type_caller) v1.0.0+（於 include 時自動 extend + include，提供 `type_caller`）

### Notes
- 本 gem 自 Abyss Portal 專案 `app/lib/lib_data_mapping.rb` v6（2024-05-17）抽出
- 設計為 Rails 專案使用；peer gem 亦僅支援 github tag 安裝，不發布至 rubygems.org

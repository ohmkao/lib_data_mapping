# lib_data_mapping

> 宣告式 Hash 資料對應 mixin — 以 CONST 對應表批次把 `src` Hash 轉換為新 Hash。
> Declarative hash-to-hash data mapping mixin — convert `src` hashes into target hashes with a constant mapping table.

[中文](#中文) | [English](#english)

---

## 中文

`LibDataMapping` 為資料轉換常見場景（API 回傳 → DB 欄位、外部格式 → 內部格式）提供宣告式 mapping：以 Hash 常數定義「目標 key ← 來源取法」，支援多種取值策略並可批次處理。

### 安裝

本 gem 與 peer dependency 皆以 GitHub tag 安裝。在 `Gemfile` 加入：

```ruby
gem "lib_type_caller",  github: "ohmkao/lib_type_caller",  tag: "v1.0.0"
gem "lib_data_mapping", github: "ohmkao/lib_data_mapping", tag: "v1.0.0"
```

然後：

```bash
bundle install
```

**需要 ActiveSupport `>= 6.0`**（`Object#in?`）。Rails 專案自動具備。

### 使用

```ruby
class OrderMapper
  include LibDataMapping

  MAPPING = {
    new_account:  :account,                                # Symbol → src[:account]
    new_active:   1,                                       # 直接值
    balance:      :self_mapping_of_balance,                # 呼叫自身方法
    created_at:   proc { |src| src[:created_at].to_i },    # Proc 自訂
    bio:          %i[user profile bio],                    # Array → dig
    ignored:      :nil,                                    # 跳過
  }.freeze

  def self_mapping_of_balance(_meth, src)
    src[:balance].to_f.round(2)
  end
end

mapper = OrderMapper.new

mapper.data_mapping(src_hash, OrderMapper::MAPPING)
# => { new_account: "...", new_active: 1, balance: 123.45, ... }

mapper.collect_data_mapping(src_array, OrderMapper::MAPPING)
# => [{...}, {...}, ...]
```

### Mapping value 型別對應表

| value 型別 | 行為 |
|---|---|
| `Symbol`（一般） | `type_caller` 取值：Hash src 做 `dig(val)`、非 Hash 做 `send(val)` |
| `Symbol` 以 `self_mapping_of_` 起頭 | 呼叫自身同名方法 `method(src)` |
| `Symbol` 以 `@` 起頭（如 `:@foo`） | 讀取 instance variable |
| `Proc` | `proc.call(src[, ext_info])` |
| `:nil` / `:pass` | 跳過此項（不會出現在結果 Hash） |
| `Array` | `src.dig(*val)` 深層取值 |
| `String` / `Integer` / 其他 | 直接 assign |

### `collect_data_mapping` 選項

```ruby
mapper.collect_data_mapping(src_arr, MAPPING,
  before:   :deep_symbolize_keys,   # 或 Proc，批次轉換前對每項執行
  after:    :compact,                # 或 Proc，批次轉換後對每項執行
  regex:    /^custom_mapping_(.*)/,  # 覆寫 self_mapping_of_* 預設 regex
  ext_info: "VIP",                   # 傳給 Proc value 的附加資訊
) do |result_hsh, src_hsh|
  # block: 每筆轉換後的 after-each hook
  result_hsh.merge(original_id: src_hsh[:id])
end
```

- `src_arr` 可以傳單筆 Hash，會自動包成 `[src]`
- `before` / `after` 為 `Symbol` 時對每項 `.send(symbol)`；為 `Proc` 時對每項 `.call`
- `block` 不傳入時略過

### 開發

```bash
bundle install
bundle exec rspec
```

### 授權

[MIT License](LICENSE)

### 相關

本 gem 自 [Abyss Portal](https://github.com/ohmkao/abyss_portal) 專案的 `app/lib/` 系列通用模組抽出。

---

## English

`LibDataMapping` provides declarative hash-to-hash mapping for common data-transformation scenarios (API response → DB fields, external → internal format). Declare a mapping `Hash` constant — "target key ← source extractor" — and convert one record or a batch.

### Installation

This gem and its peer dependency both install via GitHub tag. Add to `Gemfile`:

```ruby
gem "lib_type_caller",  github: "ohmkao/lib_type_caller",  tag: "v1.0.0"
gem "lib_data_mapping", github: "ohmkao/lib_data_mapping", tag: "v1.0.0"
```

```bash
bundle install
```

**Requires ActiveSupport `>= 6.0`** (`Object#in?`). Rails projects have it by default.

### Usage

```ruby
class OrderMapper
  include LibDataMapping

  MAPPING = {
    new_account:  :account,                                # Symbol → src[:account]
    new_active:   1,                                       # Literal
    balance:      :self_mapping_of_balance,                # Calls own method
    created_at:   proc { |src| src[:created_at].to_i },    # Proc
    bio:          %i[user profile bio],                    # Array → dig
    ignored:      :nil,                                    # Skip
  }.freeze

  def self_mapping_of_balance(_meth, src)
    src[:balance].to_f.round(2)
  end
end

mapper = OrderMapper.new

mapper.data_mapping(src_hash, OrderMapper::MAPPING)
# => { new_account: "...", new_active: 1, balance: 123.45, ... }

mapper.collect_data_mapping(src_array, OrderMapper::MAPPING)
# => [{...}, {...}, ...]
```

### Mapping Value Dispatch

| Value Type | Behavior |
|---|---|
| `Symbol` (generic) | `type_caller`: `dig(val)` for Hash src, `send(val)` for other |
| `Symbol` with `self_mapping_of_` prefix | Invokes own method `method(src)` |
| `Symbol` with `@` prefix (e.g. `:@foo`) | Reads instance variable |
| `Proc` | `proc.call(src[, ext_info])` |
| `:nil` / `:pass` | Skip (absent from result hash) |
| `Array` | `src.dig(*val)` deep access |
| `String` / `Integer` / other | Assigned as-is |

### `collect_data_mapping` Options

```ruby
mapper.collect_data_mapping(src_arr, MAPPING,
  before:   :deep_symbolize_keys,   # Or Proc — applied to each before mapping
  after:    :compact,                # Or Proc — applied to each after mapping
  regex:    /^custom_mapping_(.*)/,  # Override self_mapping_of_* regex
  ext_info: "VIP",                   # Extra arg passed to Proc values
) do |result_hsh, src_hsh|
  # block: per-record post-processing hook
  result_hsh.merge(original_id: src_hsh[:id])
end
```

- `src_arr` accepts a single `Hash`; it will be wrapped to `[src]`
- `before` / `after` as `Symbol` → `each.send(symbol)`; as `Proc` → `each.call`
- Omitting the `block` skips per-record post-processing

### Development

```bash
bundle install
bundle exec rspec
```

### License

[MIT License](LICENSE)

### Origin

Extracted from the shared utility modules under `app/lib/` in the [Abyss Portal](https://github.com/ohmkao/abyss_portal) project.

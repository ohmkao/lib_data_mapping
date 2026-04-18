# frozen_string_literal: true

require "spec_helper"

# =============================================
# 測試用類別
# =============================================
module LibDataMappingSpec
  class MapperService
    include LibDataMapping

    # 自訂 mapping 方法，供 :self_mapping_of_xxx 呼叫
    def self_mapping_of_full_name(_meth, src)
      "#{src[:first_name]} #{src[:last_name]}"
    end
  end
end

RSpec.describe LibDataMapping do
  let(:mapper) { LibDataMappingSpec::MapperService.new }

  # =============================================
  # data_mapping - 單筆轉換
  # =============================================
  describe "#data_mapping" do
    let(:src) do
      {
        first_name: "Alice",
        last_name: "Wang",
        age: 30,
        email: "alice@test.com",
        status: "active",
      }
    end

    context "Symbol value（從 src Hash 取值）" do
      it "用 Symbol key 從 src 取得對應值" do
        mapping = { name: :first_name, mail: :email }
        result = mapper.data_mapping(src, mapping)
        expect(result).to eq({ name: "Alice", mail: "alice@test.com" })
      end
    end

    context "直接值（String / Integer）" do
      it "直接賦值不從 src 取" do
        mapping = { role: "admin", priority: 1 }
        result = mapper.data_mapping(src, mapping)
        expect(result).to eq({ role: "admin", priority: 1 })
      end
    end

    context "Proc value" do
      it "使用 Proc 自訂轉換邏輯" do
        mapping = {
          display: proc { |s| "#{s[:first_name]}(#{s[:age]})" },
        }
        result = mapper.data_mapping(src, mapping)
        expect(result).to eq({ display: "Alice(30)" })
      end
    end

    context ":self_mapping_of_xxx（呼叫自身方法）" do
      it "透過 regex 匹配呼叫自身的方法" do
        mapping = { full: :self_mapping_of_full_name }
        result = mapper.data_mapping(src, mapping)
        expect(result).to eq({ full: "Alice Wang" })
      end
    end

    context ":nil / :pass 跳過" do
      it ":nil 的項目不出現在結果中" do
        mapping = { name: :first_name, skip: :nil }
        result = mapper.data_mapping(src, mapping)
        expect(result).to eq({ name: "Alice" })
        expect(result).not_to have_key(:skip)
      end

      it ":pass 的項目不出現在結果中" do
        mapping = { name: :first_name, skip: :pass }
        result = mapper.data_mapping(src, mapping)
        expect(result).not_to have_key(:skip)
      end
    end

    context "Array value（dig 深層取值）" do
      it "使用 Array 路徑 dig 取值" do
        nested_src = { user: { profile: { bio: "Hello" } } }
        mapping = { bio: %i[user profile bio] }
        result = mapper.data_mapping(nested_src, mapping)
        expect(result).to eq({ bio: "Hello" })
      end
    end

    context "ext_info 額外資訊" do
      it "Proc 可接收 ext_info 參數" do
        mapping = {
          tagged: proc { |s, ext| "#{s[:first_name]}-#{ext}" },
        }
        result = mapper.data_mapping(src, mapping, ext_info: "VIP")
        expect(result).to eq({ tagged: "Alice-VIP" })
      end
    end

    context "混合 mapping" do
      it "多種型態混合使用" do
        mapping = {
          name: :first_name,
          role: "user",
          age_display: proc { |s| "#{s[:age]}歲" },
          full: :self_mapping_of_full_name,
          ignored: :nil,
        }
        result = mapper.data_mapping(src, mapping)
        expect(result).to eq({
                               name: "Alice",
                               role: "user",
                               age_display: "30歲",
                               full: "Alice Wang",
                             })
      end
    end
  end

  # =============================================
  # collect_data_mapping - 批次轉換
  # =============================================
  describe "#collect_data_mapping" do
    let(:src_arr) do
      [
        { first_name: "Alice", last_name: "Wang", age: 30 },
        { first_name: "Bob", last_name: "Chen", age: 25 },
      ]
    end
    let(:mapping) { { name: :first_name, age: :age } }

    it "對每筆資料套用 mapping" do
      result = mapper.collect_data_mapping(src_arr, mapping)
      expect(result).to eq([
                             { name: "Alice", age: 30 },
                             { name: "Bob", age: 25 },
                           ])
    end

    context "before 前置處理" do
      it "使用 Symbol 呼叫前置方法" do
        str_arr = [{ "first_name" => "Alice", "age" => 30 }]
        result = mapper.collect_data_mapping(str_arr, mapping, before: :deep_symbolize_keys)
        expect(result).to eq([{ name: "Alice", age: 30 }])
      end

      it "使用 Proc 作為前置處理" do
        before_proc = proc { |item| item.merge(first_name: item[:first_name].upcase) }
        result = mapper.collect_data_mapping(src_arr, mapping, before: before_proc)
        expect(result.first[:name]).to eq("ALICE")
      end
    end

    context "after 後置處理" do
      it "使用 Symbol 呼叫後置方法" do
        mapping_with_nil = { name: :first_name, missing: :nonexistent }
        result = mapper.collect_data_mapping(src_arr, mapping_with_nil, after: :compact)
        # compact 對 Hash 移除 nil value
        result.each { |h| expect(h).not_to have_value(nil) }
      end

      it "使用 Proc 作為後置處理" do
        after_proc = proc { |item| item.merge(processed: true) }
        result = mapper.collect_data_mapping(src_arr, mapping, after: after_proc)
        result.each { |h| expect(h[:processed]).to be true }
      end
    end

    context "block 支援" do
      it "可傳入 block 對每筆結果做額外處理" do
        result = mapper.collect_data_mapping(src_arr, mapping) do |hsh, src|
          hsh.merge(raw_last_name: src[:last_name])
        end
        expect(result.first[:raw_last_name]).to eq("Wang")
        expect(result.last[:raw_last_name]).to eq("Chen")
      end
    end

    context "輸入不是 Array" do
      it "單筆 Hash 自動包裝為 Array 處理" do
        single = { first_name: "Alice", last_name: "Wang", age: 30 }
        result = mapper.collect_data_mapping(single, mapping)
        expect(result).to eq([{ name: "Alice", age: 30 }])
      end
    end
  end

  # =============================================
  # data_arr_handler
  # =============================================
  describe "#data_arr_handler" do
    it "handle_proc 為 nil 時直接回傳原陣列" do
      arr = [{ a: 1 }]
      result = mapper.data_arr_handler(arr, nil)
      expect(result).to eq(arr)
    end

    it "handle_proc 為 Proc 時對每項套用" do
      arr = [{ a: 1 }, { a: 2 }]
      result = mapper.data_arr_handler(arr, proc { |h| h.merge(b: 99) })
      expect(result).to eq([{ a: 1, b: 99 }, { a: 2, b: 99 }])
    end

    it "handle_proc 為 Symbol 時對每項 send" do
      arr = [{ "a" => 1 }, { "b" => 2 }]
      result = mapper.data_arr_handler(arr, :symbolize_keys)
      expect(result).to eq([{ a: 1 }, { b: 2 }])
    end
  end
end

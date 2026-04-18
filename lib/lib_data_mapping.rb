# frozen_string_literal: true

require "active_support/core_ext/hash/keys" # Hash#deep_symbolize_keys / #symbolize_keys（before/after 選項常用）
require "active_support/core_ext/object/inclusion" # Object#in?

# Peer dependencies: see README "Installation"
begin
  require "lib_type_caller"
rescue LoadError
  raise LoadError,
        "lib_data_mapping requires lib_type_caller. " \
          "See README Installation section for required Gemfile entries."
end

require_relative "lib_data_mapping/version"

# ===-===-===-------------------------------------===-===-===
# ===-=== Summary & Description ===-===
# Name:
#   LibDataMapping
# Description:
#   Hash Data Mapping CONST process convert New Hash
#
# ===-=== Setup & Use ===-===
# Require File:
#   'lib_type_caller'
# Setup:
#   include LibDataMapping
# Use:
#   collect_data_mapping(src_arr, set_map, regex: /^self_mapping_of_(.*)/, before: nil, after: nil)
#   data_mapping(src, set_map, opts = {})
#
# ===-=== Example ===-===
# Example:
#   -->
#     data_src_arr = [
#       {
#         account: 'Oper_2',
#         currency_for_display: 'Display 1',
#         balance: 123.45,
#         created_at: Wed, 22 Dec 2021 08:26:34.731940000 UTC +00:00,
#       }
#     ]
#     TRANSFER_MANAGER_MAPPING = {
#       new_account: :account,
#       new_active: 1,
#       new_draw_limit: 1,
#       new_currency_for_display: :currency_for_display,
#       balance: :self_balance,
#       new_created_at: proc { |src|
#         src.created_at.to_i
#       }
#     }.freeze
#     def transfer
#       @new_src_arr = collect_data_mapping(data_src_arr, TRANSFER_MANAGER_MAPPING)
#     end
#     def balance(src)
#       src.balance.to_d
#     end
#
#   <--
#     @new_src_arr=[
#       {new_account: "Oper_2",
#        new_active: 1,
#        new_draw_limit: 1,
#        new_currency_for_display: "Display 1",
#        balance: 0.12345e3,
#        new_created_at: 1640161594,
#       }
#     ]
#
# ===-===-===-------------------------------------===-===-===
module LibDataMapping
  def self.included(base)
    base.extend(MappingMethods)
    base.include(MappingMethods)
    base.extend(LibTypeCaller)
    base.include(LibTypeCaller)
  end

  module MappingMethods
    MAPPING_REGEX = /^self_mapping_of_(.*)/
    # === Collect Data Mapping === #
    #
    # Ex:
    #   src_arr -> [{}...]
    #     ==> data source with Array Hash
    #   set_map ->  {}
    #     ==> CONST conversion format
    #   opts ->
    #     before -> :deep_symbolize_keys
    #       ==> before handler src_arr, use :deep_symbolize_keys or etc... (for Hash Class)
    #     after -> :compact
    #       ==> after handler, use :compact or etc... (for Hash Class)
    #     regex -> :self_xxx_zzz
    #       ==> set regexp format, call method `self.xxx_zzz`
    #     ext_info -> nil
    #       ==> extra info for data_mapping
    #
    def collect_data_mapping(src_arr, set_map, opts = {}, &_block)
      regex_ = opts[:regex] || MAPPING_REGEX
      ext_info_ = opts[:ext_info]
      before_ = opts[:before]
      after_ = opts[:after]

      src_arr = src_arr.is_a?(Array) ? src_arr : [src_arr]
      ans_arr = data_arr_handler(src_arr, before_).each_with_object([]) do |src, arr|
        hsh = data_mapping(src, set_map, regex: regex_, ext_info: ext_info_)

        # merge raw data to hsh if BET_RAW_DATA_SAVE is set and value is true
        hsh = yield(hsh, src) if block_given?

        arr << hsh
      end
      data_arr_handler(ans_arr, after_)
    end

    # === Data Mapping === #
    # Ex:
    #   src -> {}
    #     ==> data source
    #   set_map -> {}
    #     ==> conversion format
    #   opts ->
    #     regex -> :self_xxx_zzz
    #       ==> set regexp format, call method `self.xxx_zzz`
    #     ext_info -> nil
    #       ==> extra info for data_mapping
    #
    def data_mapping(src, set_map, opts = {})
      regex_ = opts[:regex] || MAPPING_REGEX
      ext_info_ = opts[:ext_info]

      set_map.each_with_object({}) do |(key, val), hah|
        next if val.in? %i[nil pass]

        hah[key] = type_caller(val, src, regex_sym: regex_, ext_info: ext_info_)
      end
    end

    # === Helper Method === #
    # Ex:
    #   src -> {}
    #     ==> data source
    #   handle_proc -> block method
    #     ==> conversion format
    #
    def data_arr_handler(src, handle_proc)
      return src if handle_proc.nil?

      return src.map { |val| handle_proc.call(val) } if handle_proc.is_a?(Proc)

      src.map { |val| val.send(handle_proc) }
    end
  end
end

#!/usr/bin/env bash
# Tests for utf-8-byte-counter. Run with: bash test_utf_8_byte_counter.sh
set -euo pipefail

# Resolve the directory of this script so we can source the library next to it.
SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=utf_8_byte_counter.sh
source "${SCRIPT_DIR}/utf_8_byte_counter.sh"

assert_eq() {
  local expected=$1
  local actual=$2
  local label=$3
  if [[ "$expected" == "$actual" ]]; then
    printf 'ok - %s\n' "$label"
  else
    printf 'not ok - %s\n' "$label"
    printf '  expected: %q\n' "$expected"
    printf '  actual:   %q\n' "$actual"
    exit 1
  fi
}

# --- ASCII: one byte per code point ---
result=$(printf 'hello' | count_bytes_and_code_points)
assert_eq '5 5' "$result" 'ascii bytes and code points'

# --- Empty input ---
result=$(printf '' | count_bytes_and_code_points)
assert_eq '0 0' "$result" 'empty input'

# --- Two-byte code point: U+00E9 (é) is 0xC3 0xA9 ---
result=$(printf '\xC3\xA9' | count_bytes_and_code_points)
assert_eq '2 1' "$result" 'two-byte code point'

# --- Three-byte code point: U+20AC (€) is 0xE2 0x82 0xAC ---
result=$(printf '\xE2\x82\xAC' | count_bytes_and_code_points)
assert_eq '3 1' "$result" 'three-byte code point'

# --- Four-byte code point: U+1F600 (😀) is 0xF0 0x9F 0x98 0x80 ---
result=$(printf '\xF0\x9F\x98\x80' | count_bytes_and_code_points)
assert_eq '4 1' "$result" 'four-byte code point'

# --- Mixed content ---
result=$(printf 'a\xC3\xA9b' | count_bytes_and_code_points)
assert_eq '4 3' "$result" 'mixed ascii and multi-byte'

# --- count_bytes and count_code_points helpers ---
assert_eq '2' "$(printf '\xC3\xA9' | count_bytes)" 'count_bytes helper'
assert_eq '1' "$(printf '\xC3\xA9' | count_code_points)" 'count_code_points helper'

# --- Truncation detection ---
assert_eq 'yes' "$(printf '\xC3' | is_truncated)" 'truncated two-byte sequence'
assert_eq 'yes' "$(printf '\xE2\x82' | is_truncated)" 'truncated three-byte sequence'
assert_eq 'no' "$(printf '\xC3\xA9' | is_truncated)" 'complete two-byte sequence'
assert_eq 'no' "$(printf 'hello' | is_truncated)" 'ascii is not truncated'
assert_eq 'no' "$(printf '' | is_truncated)" 'empty input is not truncated'

# --- Trailing continuation bytes after a complete sequence are not truncation ---
assert_eq 'no' "$(printf '\xC3\xA9\x80' | is_truncated)" 'stray continuation byte is not truncation'

printf '1..14\n'

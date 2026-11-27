#!/usr/bin/env bash
# utf-8-byte-counter: count code points versus bytes on stdin.
#
# Why a shell library? The problem is small and self-contained, and the
# most direct way to inspect byte-level behaviour on a Unix system is with
# shell builtins. No external tools are required beyond bash and coreutils.
#
# The single design decision: we count code points by counting UTF-8 lead
# bytes (bytes that are not continuation bytes, i.e. not in 0x80..0xBF).
# This is correct for any well-formed UTF-8 input and degrades predictably
# on malformed input: a stray continuation byte is simply not counted as a
# code point, and a truncated multi-byte sequence contributes its lead byte.
# We do not validate; validation would require a full decoder and would
# turn a counting tool into a parser.

set -euo pipefail

# count_bytes_and_code_points reads stdin and prints two numbers on one line:
#   <byte_count> <code_point_count>
# It uses `od -An -tu1 -v` to get every byte as an unsigned decimal integer,
# one per line. That is available in coreutils and produces deterministic
# output with no locale dependence.
count_bytes_and_code_points() {
  local -a bytes
  local byte
  local byte_count=0
  local cp_count=0

  # `mapfile` reads the whole stream into an array without a subshell, so
  # the counters below are visible after the loop.
  mapfile -t bytes < <(od -An -tu1 -v | tr -s ' ' '\n' | sed '/^$/d')

  for byte in "${bytes[@]}"; do
    byte_count=$((byte_count + 1))
    # Continuation bytes are 0x80..0xBF (128..191). Everything else starts
    # a code point, including ASCII and the lead bytes of multi-byte forms.
    if (( byte < 128 || byte > 191 )); then
      cp_count=$((cp_count + 1))
    fi
  done

  printf '%d %d\n' "$byte_count" "$cp_count"
}

# count_bytes prints only the byte count for stdin.
count_bytes() {
  local result
  result=$(count_bytes_and_code_points)
  printf '%s\n' "${result%% *}"
}

# count_code_points prints only the code point count for stdin.
count_code_points() {
  local result
  result=$(count_bytes_and_code_points)
  printf '%s\n' "${result##* }"
}

# is_truncated reports whether the byte stream ends in the middle of a
# multi-byte sequence. It prints `yes` or `no` and exits 0 in both cases.
#
# A stream is truncated if the final lead byte announces more continuation
# bytes than actually follow it at the end of input. We scan backwards from
# the last byte, counting trailing continuation bytes, then look at the lead
# byte that precedes them.
is_truncated() {
  local -a bytes
  local byte
  local i
  local trailing=0
  local expected

  mapfile -t bytes < <(od -An -tu1 -v | tr -s ' ' '\n' | sed '/^$/d')

  if (( ${#bytes[@]} == 0 )); then
    printf 'no\n'
    return 0
  fi

  # Count trailing continuation bytes.
  i=$(( ${#bytes[@]} - 1 ))
  while (( i >= 0 )); do
    byte=${bytes[i]}
    if (( byte >= 128 && byte <= 191 )); then
      trailing=$((trailing + 1))
      i=$((i - 1))
    else
      break
    fi
  done

  if (( i < 0 )); then
    # The entire stream is continuation bytes; the first one is a stray
    # lead-less byte, which we treat as malformed but not truncated.
    printf 'no\n'
    return 0
  fi

  byte=${bytes[i]}
  if (( byte >= 194 && byte <= 223 )); then
    expected=2
  elif (( byte >= 224 && byte <= 239 )); then
    expected=3
  elif (( byte >= 240 && byte <= 244 )); then
    expected=4
  else
    printf 'no\n'
    return 0
  fi

  if (( trailing + 1 < expected )); then
    printf 'yes\n'
  else
    printf 'no\n'
  fi
}

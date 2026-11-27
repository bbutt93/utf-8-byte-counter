# utf-8-byte-counter

Counts code points versus bytes on stdin so you can see exactly where a
multi-byte UTF-8 sequence begins, ends, or gets cut off.

```bash
source utf_8_byte_counter.sh

printf 'h\xC3\xA9llo' | count_bytes_and_code_points
# => 6 5

printf 'h\xC3\xA9llo' | count_bytes
# => 6

printf 'h\xC3\xA9llo' | count_code_points
# => 5

printf '\xE2\x82' | is_truncated
# => yes
```

## Why this exists

The problem is that byte counts and code point counts diverge the moment
text leaves ASCII, and the divergence is exactly what you need to diagnose
truncation. A tool that reports only one number hides the bug. This library
reports both, and adds a truncation check that scans backwards from the end
of the stream to see whether the final lead byte got all the continuation
bytes it promised.

The trade-off: we do not validate UTF-8. A full decoder would reject
malformed input, but it would also turn a counting tool into a parser and
would need to buffer the whole stream. Instead we count lead bytes, which is
correct for well-formed input and gives a predictable, useful answer for
malformed input. A stray continuation byte is not counted as a code point;
a truncated sequence contributes its lead byte. If you need strict
validation, this is not the tool.

## The awkward edge

`is_truncated` only looks at the end of the stream. If the input contains a
malformed sequence in the middle followed by valid text, `is_truncated`
returns `no` because the stream does not end mid-sequence. That is the
intended reading of "truncated": the final sequence is incomplete.

## API

- `count_bytes_and_code_points` — reads stdin, prints `<bytes> <code_points>`.
- `count_bytes` — reads stdin, prints the byte count.
- `count_code_points` — reads stdin, prints the code point count.
- `is_truncated` — reads stdin, prints `yes` or `no`.

All functions read stdin to EOF. They are pure with respect to their input
and produce deterministic output.

#!/usr/bin/env bash
# Checks for the scanner and the renderer. No external tools required.
set -u

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=../lib/scan.sh
. "$ROOT/lib/scan.sh"
# shellcheck source=../lib/emit.sh
. "$ROOT/lib/emit.sh"

pass=0
fail=0

check() {
  local name=$1 want=$2 got=$3
  if [ "$want" = "$got" ]; then
    pass=$((pass + 1))
  else
    fail=$((fail + 1))
    printf 'FAIL %s\n  want: %s\n  got:  %s\n' "$name" "$want" "$got"
  fi
}

line='{"time":"2024-05-02T11:04:07.512Z","level":"info","msg":"resolve dns","host":"ns1","rcode":"NOERROR"}'

check "level" "INFO" "$(tt_level "$line")"
check "clock" "11:04:07" "$(tt_ts "$line")"
check "field" "ns1" "$(tt_get "$line" host)"
check "keys" "time level msg host rcode" "$(tt_keys "$line" | tr '\n' ' ' | sed 's/ $//')"

if tt_get "$line" absent >/dev/null; then
  fail=$((fail + 1))
  printf 'FAIL missing key returned success\n'
else
  pass=$((pass + 1))
fi

escaped='{"msg":"say \"hi\"","n":3}'
check "escaped quote" 'say "hi"' "$(tt_get "$escaped" msg)"
check "number" "3" "$(tt_get "$escaped" n)"

nested='{"msg":"x","ctx":{"a":1},"tail":"z"}'
check "after nested" "z" "$(tt_get "$nested" tail)"
check "nested marker" "ctx={...}" "$(tt_render "$nested" | awk '{ print $4 }')"

arr='{"msg":"list","tags":["a","b"],"id":7}'
check "after array" "7" "$(tt_get "arr" id 2>/dev/null || tt_get "$arr" id)"
check "array marker" "tags={...}" "$(tt_render "$arr" | awk '{ print $4 }')"

TT_COLOR=0
tt_init_color
TT_WIDTH=0
TT_FIELDS=""
check "render" "11:04:07 INFO  resolve dns host=ns1 rcode=NOERROR" "$(tt_render "$line")"

TT_FIELDS="host"
check "filter" "11:04:07 INFO  resolve dns host=ns1" "$(tt_render "$line")"
TT_FIELDS=""

TT_WIDTH=24
check "truncate" "11:04:07 INFO  resolve~" "$(tt_render "$line")"
TT_WIDTH=0

printf '%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]

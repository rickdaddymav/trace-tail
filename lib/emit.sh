# shellcheck shell=bash
# Rendering helpers for bin/trace-tail.

TT_COLOR=${TT_COLOR:-auto}
TT_RAW=${TT_RAW:-0}
TT_FIELDS=${TT_FIELDS:-}
TT_WIDTH=${TT_WIDTH:-0}
TT_SKIP=" time ts timestamp level severity lvl msg message event "

tt_init_color() {
  if [ "$TT_COLOR" = "auto" ]; then
    if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
      TT_COLOR=1
    else
      TT_COLOR=0
    fi
  fi
  if [ "$TT_COLOR" = "1" ]; then
    C_DIM=$'\033[2m'
    C_RED=$'\033[31m'
    C_YEL=$'\033[33m'
    C_GRN=$'\033[32m'
    C_OFF=$'\033[0m'
  else
    C_DIM=""
    C_RED=""
    C_YEL=""
    C_GRN=""
    C_OFF=""
  fi
}

tt_paint() {
  case "$1" in
    ERROR|FATAL) printf '%s' "$C_RED" ;;
    WARN|WARNING) printf '%s' "$C_YEL" ;;
    INFO) printf '%s' "$C_GRN" ;;
    *) printf '%s' "$C_DIM" ;;
  esac
}

tt_level() {
  local line=$1 raw=""
  raw=$(tt_get "$line" level) || raw=$(tt_get "$line" severity) || raw=$(tt_get "$line" lvl) || raw=""
  if [ -z "$raw" ]; then
    printf '%s' "----"
    return 0
  fi
  printf '%s' "$raw" | tr '[:lower:]' '[:upper:]'
}

tt_ts() {
  local line=$1 raw=""
  raw=$(tt_get "$line" time) || raw=$(tt_get "$line" ts) || raw=$(tt_get "$line" timestamp) || raw=""
  if [ -z "$raw" ]; then
    printf '%s' "--:--:--"
    return 0
  fi
  case "$raw" in
    *T*) raw=${raw#*T} ;;
    *" "*) raw=${raw#* } ;;
  esac
  raw=${raw%Z}
  raw=${raw%%.*}
  printf '%s' "${raw:0:8}"
}

tt_wanted() {
  if [ -z "$TT_FIELDS" ]; then
    return 0
  fi
  case ",$TT_FIELDS," in
    *",$1,"*) return 0 ;;
    *) return 1 ;;
  esac
}

tt_truncate() {
  local text=$1 width=$2
  if [ "$width" -gt 0 ] && [ "${#text}" -gt "$width" ]; then
    printf '%s~' "${text:0:width-1}"
  else
    printf '%s' "$text"
  fi
}

tt_render() {
  local line=$1 ts lvl msg body k v avail
  ts=$(tt_ts "$line")
  lvl=$(tt_level "$line")
  msg=$(tt_get "$line" msg) || msg=$(tt_get "$line" message) || msg=$(tt_get "$line" event) || msg=""
  if [ -z "$msg" ]; then
    msg="(no message)"
  fi
  body=$msg
  while IFS=$'\t' read -r k v; do
    [ -n "$k" ] || continue
    case "$TT_SKIP" in
      *" $k "*) continue ;;
    esac
    tt_wanted "$k" || continue
    if tt_is_nested "$v"; then
      v="{...}"
    fi
    body="$body $k=$v"
  done < <(tt_fields "$line")
  if [ "$TT_WIDTH" -gt 0 ]; then
    avail=$((TT_WIDTH - 16))
    if [ "$avail" -lt 8 ]; then avail=8; fi
    body=$(tt_truncate "$body" "$avail")
  fi
  printf '%s%s%s %s%-5s%s %s\n' "$C_DIM" "$ts" "$C_OFF" "$(tt_paint "$lvl")" "$lvl" "$C_OFF" "$body"
}

tt_stream() {
  local line
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      "") continue ;;
      "{"*) ;;
      *) printf '%s\n' "$line"; continue ;;
    esac
    if [ "$TT_RAW" = "1" ]; then
      printf '%s\n' "$line"
      continue
    fi
    tt_render "$line"
  done
}

tt_config_get() {
  local file=$1 key=$2 line value
  [ -r "$file" ] || return 1
  while IFS= read -r line; do
    case "$line" in
      "$key"*=*)
        value=${line#*=}
        value=${value%%#*}
        value=${value#"${value%%[![:space:]]*}"}
        value=${value%"${value##*[![:space:]]}"}
        value=${value%\"}
        value=${value#\"}
        printf '%s' "$value"
        return 0
        ;;
    esac
  done < "$file"
  return 1
}

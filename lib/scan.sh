# shellcheck shell=bash
# Top-level JSON field scanner for JSONL traces. No jq, no python.

tt_fields() {
  awk '
    BEGIN { q = sprintf("%c", 34); bs = sprintf("%c", 92); tab = sprintf("%c", 9); nl = sprintf("%c", 10) }
    function trim(s, c) {
      while (length(s) > 0) {
        c = substr(s, 1, 1)
        if (c != " " && c != tab) break
        s = substr(s, 2)
      }
      while (length(s) > 0) {
        c = substr(s, length(s), 1)
        if (c != " " && c != tab) break
        s = substr(s, 1, length(s) - 1)
      }
      return s
    }
    {
      s = $0
      n = length(s)
      depth = 0
      i = 1
      while (i <= n) {
        c = substr(s, i, 1)
        if (c == q) {
          if (depth != 1) {
            i++
            while (i <= n) {
              d = substr(s, i, 1)
              if (d == bs) { i += 2; continue }
              if (d == q) { i++; break }
              i++
            }
            continue
          }
          key = ""
          j = i + 1
          while (j <= n) {
            d = substr(s, j, 1)
            if (d == bs) { key = key substr(s, j + 1, 1); j += 2; continue }
            if (d == q) break
            key = key d
            j++
          }
          m = j + 1
          while (m <= n) {
            d = substr(s, m, 1)
            if (d != " " && d != tab) break
            m++
          }
          if (substr(s, m, 1) != ":") { i = j + 1; continue }
          i = m + 1
          while (i <= n) {
            d = substr(s, i, 1)
            if (d != " " && d != tab) break
            i++
          }
          val = ""
          if (substr(s, i, 1) == q) {
            i++
            while (i <= n) {
              d = substr(s, i, 1)
              if (d == bs) { val = val substr(s, i + 1, 1); i += 2; continue }
              if (d == q) { i++; break }
              val = val d
              i++
            }
          } else {
            start = i
            while (i <= n) {
              d = substr(s, i, 1)
              if (d == "," || d == "}" || d == "]") break
              i++
            }
            val = trim(substr(s, start, i - start))
          }
          printf "%s%c%s%c", key, tab, val, nl
          continue
        }
        if (c == "{" || c == "[") { depth++; i++; continue }
        if (c == "}" || c == "]") { depth--; i++; continue }
        i++
      }
    }
  '
}

tt_get() {
  local line=$1 want=$2 k v
  while IFS=$'\t' read -r k v; do
    if [ "$k" = "$want" ]; then
      printf '%s' "$v"
      return 0
    fi
  done < <(tt_fields "$line")
  return 1
}

tt_keys() {
  tt_fields "$1" | cut -f1
}

tt_is_nested() {
  case "$1" in
    "{"*|"["*) return 0 ;;
    *) return 1 ;;
  esac
}

#!/usr/bin/env bash
# Builds plain-text Spamhaus DROP feeds (one CIDR per line) for WatchGuard
# custom dynamic aliases, from Spamhaus' JSON-lines DROP files.
#
# Output: feeds/spamhaus-drop-v4.txt and feeds/spamhaus-drop-v6.txt
# The header holds only the Spamhaus timestamp, so a file changes (and gets
# committed) only when Spamhaus publishes new data.
set -euo pipefail

OUT_DIR="${OUT_DIR:-feeds}"
SRC_BASE="${SRC_BASE:-https://www.spamhaus.org/drop}"
UA="Defendix-threat-feeds (+https://github.com/Defendix/threat-feeds)"

# Refuse to publish a suspiciously small list (broken download or format
# change): the previous good file stays in place instead.
MIN_V4="${MIN_V4:-500}"
MIN_V6="${MIN_V6:-5}"

mkdir -p "$OUT_DIR"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

build() {
  local family="$1" min="$2" pattern="$3"
  local src="$SRC_BASE/drop_${family}.json"
  local json="$tmp/drop_${family}.json"
  local out="$OUT_DIR/spamhaus-drop-${family}.txt"

  if [[ -f "$src" ]]; then
    cp "$src" "$json"            # local file (tests)
  else
    curl -fsSL --retry 3 --retry-delay 15 -A "$UA" "$src" -o "$json"
  fi

  # Data lines carry "cidr"; the last line is a metadata object.
  jq -r 'select(.cidr != null) | .cidr' "$json" \
    | grep -E "$pattern" | sort -u > "$tmp/cidrs_${family}"

  local count
  count="$(wc -l < "$tmp/cidrs_${family}" | tr -d ' ')"
  if (( count < min )); then
    echo "::error::DROP ${family}: only ${count} entries (minimum ${min}); keeping previous file"
    return 1
  fi

  local ts copyright when
  ts="$(jq -r 'select(.type == "metadata") | .timestamp // empty' "$json" | head -n1)"
  copyright="$(jq -r 'select(.type == "metadata") | .copyright // empty' "$json" | head -n1)"
  if [[ "$ts" =~ ^[0-9]+$ ]]; then
    when="$(date -u -d "@$ts" '+%Y-%m-%d %H:%M:%S UTC')"
  else
    when="${ts:-unknown}"
  fi

  {
    echo "# Spamhaus DROP (Don't Route Or Peer) - IP${family}"
    echo "# ${copyright:-(c) The Spamhaus Project SLU}"
    echo "# Spamhaus list timestamp: ${when}"
    echo "# Source: ${src}"
    echo "# Terms: https://www.spamhaus.org/drop/terms/"
    echo "# Converted to plain text by Defendix for WatchGuard custom dynamic aliases."
    echo "# Entries: ${count}"
    cat "$tmp/cidrs_${family}"
  } > "$out"

  echo "DROP ${family}: ${count} entries, Spamhaus timestamp ${when} -> ${out}"
}

status=0
build v4 "$MIN_V4" '^[0-9]{1,3}(\.[0-9]{1,3}){3}/[0-9]{1,2}$' || status=1
build v6 "$MIN_V6" '^[0-9a-fA-F:]+/[0-9]{1,3}$'                || status=1
exit "$status"

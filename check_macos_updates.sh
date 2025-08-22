#!/bin/bash

set -euo pipefail
SWU="/usr/sbin/softwareupdate"
OSA="/usr/bin/osascript"
OPEN="/usr/bin/open"

STATE_DIR="$HOME/.cache/macos-updatecheck"
STATE_FILE="$STATE_DIR/.last_recommended_updates"
SNOOZE_FILE="$STATE_DIR/.update_snooze_until"
BOOT_FILE="$STATE_DIR/.last_boot_id"
IGNORED_LABELS_FILE="$STATE_DIR/.ignored_update_labels"

: "${RUN_DEBUG:=1}"
: "${SNOOZE_SECONDS:=3600}" # Default: 1 hour

mkdir -p "$STATE_DIR"

# ---------- BOOT + SESSION STATE ----------
# Get a stable boot identifier (epoch seconds)
current_boot="$(/usr/sbin/sysctl -n kern.boottime | awk -F'[ ,]' '{print $5}')"

# Session-scoped ignore file (clears on reboot)
SESSION_IGNORE_FILE="/tmp/.ignored_update_labels_${USER}_${current_boot}"

# Clear snooze after reboot so we prompt immediately at login
if [[ ! -f "$BOOT_FILE" ]] || [[ "$(cat "$BOOT_FILE" 2>/dev/null)" != "$current_boot" ]]; then
  rm -f "$SNOOZE_FILE"
  echo "$current_boot" > "$BOOT_FILE"
fi

dbg() { [[ "${RUN_DEBUG:-0}" == "1" ]] && echo "[DEBUG] $*"; }

if [[ -f "$SNOOZE_FILE" ]]; then
  now=$(date +%s)
  until_ts=$(cat "$SNOOZE_FILE" 2>/dev/null || echo 0)
  if [[ "$until_ts" =~ ^[0-9]+$ ]] && (( now < until_ts )); then
    dbg "Snoozed until $(date -r "$until_ts") — exiting."
    exit 0
  else
    rm -f "$SNOOZE_FILE"
  fi
fi

# --- fetch updates ---
OUT="$("$SWU" --list 2>&1 || true)"
dbg "----- softwareupdate --list -----"
dbg "$OUT"

if grep -q "No new software available." <<<"$OUT"; then
  dbg "No new software."
  rm -f "$STATE_FILE"
  exit 0
fi

# --- parse labels that have Recommended: YES in their block ---
labels="$(echo "$OUT" | awk '
  BEGIN { label=""; haveLabel=0 }
  /^\* Label:/ { label=$0; sub(/^\* Label: /,"",label); haveLabel=1; next }
  /Recommended:[[:space:]]+YES/ {
    if (haveLabel && length(label) > 0) {
      print label
      label=""; haveLabel=0
    }
  }
')"

dbg "----- Recommended labels parsed -----"
dbg "${labels:-"(none)"}"
[[ -z "$labels" ]] && exit 0

current="$(echo "$labels" | paste -sd '|' -)"
prev="$( [[ -f "$STATE_FILE" ]] && cat "$STATE_FILE" || echo "" )"

# --- SESSION-ONLY IGNORE LIST ---
touch "$SESSION_IGNORE_FILE"
touch "$IGNORED_LABELS_FILE"
if grep -Fxq "$current" "$SESSION_IGNORE_FILE"; then
  dbg "Current label is in session ignore list; exiting."
  exit 0
fi
if grep -Fxq "$current" "$IGNORED_LABELS_FILE"; then
  dbg "Current label is in persistent ignore list; exiting."
  exit 0
fi

# --- show a blocking modal alert that requires action ---

# Format snooze label
format_snooze() {
  local secs="$1"
  if (( secs < 60 )); then
    echo "${secs}s"
  elif (( secs < 3600 )); then
    echo "$((secs/60))m"
  else
    local h=$((secs/3600))
    local m=$(((secs%3600)/60))
    if (( m == 0 )); then
      echo "${h}h"
    else
      echo "${h}h ${m}m"
    fi
  fi
}
SNOOZE_LABEL="$(format_snooze "$SNOOZE_SECONDS")"

msg="Recommended updates detected:
${labels}

Choose what to do:"
button=$("$OSA" <<EOF
set theButton to button returned of (display alert "macOS updates available" message "$msg" as critical buttons {"Ignore this update","Remind in ${SNOOZE_LABEL}","Open Update Settings"} default button "Open Update Settings")
return theButton
EOF
)

dbg "User selected: $button"

case "$button" in
  "Open Update Settings")
    "$OPEN" 'x-apple.systempreferences:com.apple.Software-Update-Settings.extension' || true
    ;;
  "Remind in ${SNOOZE_LABEL}")
    until_ts=$(python3 - <<PY
import time
print(int(time.time() + ${SNOOZE_SECONDS}))
PY
)
    echo "$until_ts" > "$SNOOZE_FILE"
    dbg "Snoozed until $(date -r "$until_ts")"
    ;;
  "Ignore this update")
    # Persistent ignore: never remind for this update again
    echo "$current" >> "$IGNORED_LABELS_FILE"
    dbg "Added to persistent ignore list: $current"
    ;;
esac

echo "$current" > "$STATE_FILE"

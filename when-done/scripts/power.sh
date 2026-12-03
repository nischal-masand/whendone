#!/bin/bash
# when-done: put this Mac to sleep or shut it down after a countdown you can cancel.
#
#   power.sh sleep    [--delay 30] [--dry-run]   start the countdown, then sleep
#   power.sh shutdown [--delay 30] [--dry-run]   start the countdown, then shut down
#   power.sh cancel                              stop a countdown that is running
#   power.sh status                              is a countdown running?
#   power.sh check                               can this Mac be shut down from here?
#
# The countdown runs in the background, so the command returns at once and
# Claude can finish its reply. A dialog shows the countdown with a Cancel button.
# --delay takes seconds (90), or 90s / 2m. --dry-run does everything except the
# final sleep or shut down. Log: ~/Library/Logs/when-done.log

set -u

STATE_DIR="$HOME/Library/Caches/when-done"
PID_FILE="$STATE_DIR/pending"
LOG_FILE="$HOME/Library/Logs/when-done.log"
SELF="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"

mkdir -p "$STATE_DIR" "$(dirname "$LOG_FILE")"

log() { printf '%s  %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >>"$LOG_FILE"; }

# Prints "pid action deadline" if a countdown is running, else returns 1.
pending() {
  [ -f "$PID_FILE" ] || return 1
  local pid action deadline
  read -r pid action deadline <"$PID_FILE" || return 1
  if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null &&
     ps -p "$pid" -o command= 2>/dev/null | grep -q 'power.sh __worker'; then
    echo "$pid $action $deadline"
    return 0
  fi
  rm -f "$PID_FILE"
  return 1
}

cancel_pending() {
  local info pid
  info="$(pending)" || return 1
  pid="${info%% *}"
  kill -TERM "$pid" 2>/dev/null
  rm -f "$PID_FILE"
  return 0
}

verb() { [ "$1" = shutdown ] && echo "shut down" || echo "sleep"; }

parse_delay() {
  local v="$1" n
  case "$v" in
    *m) n="${v%m}"; case "$n" in ''|*[!0-9]*) return 1;; esac; n=$((n * 60)) ;;
    *s) n="${v%s}" ;;
    *)  n="$v" ;;
  esac
  case "$n" in ''|*[!0-9]*) return 1;; esac
  [ "$n" -lt 3 ] && n=3
  echo "$n"
}

DIALOG_SCRIPT='on run argv
  set msg to item 1 of argv
  set secs to (item 2 of argv) as integer
  set goLabel to item 3 of argv
  activate
  try
    display dialog msg with title "When done" buttons {"Cancel", goLabel} default button goLabel cancel button "Cancel" giving up after secs with icon caution
  on error number -128
    return "cancel"
  end try
  return "go"
end run'

# ---------------------------------------------------------------- background worker
worker() {
  local action="$1" delay="$2" dry="$3" child="" out result rc
  local v; v="$(verb "$action")"

  on_stop() {
    [ -n "$child" ] && kill "$child" 2>/dev/null
    log "Cancelled: $v."
    rm -f "$PID_FILE"
    exit 0
  }
  trap on_stop TERM INT

  local msg="Claude is done. Your Mac will $v in $delay seconds."
  [ "$dry" = 1 ] && msg="$msg

(Test run: nothing will actually happen.)"
  local go_label="Sleep now"
  [ "$action" = shutdown ] && go_label="Shut down now"

  log "Countdown started: $v in ${delay}s$([ "$dry" = 1 ] && echo ' (test run)')."

  local note=""
  [ "$dry" = 1 ] && note="

Test run: nothing will actually happen."

  # Live countdown box (countdown.js). If it can't run, use the plain dialog,
  # whose text can't change while it is showing.
  out="$(mktemp -t when-done)"
  osascript -l JavaScript "$(dirname "$SELF")/countdown.js" "$v" "$delay" "$go_label" "$note" >"$out" 2>>"$LOG_FILE" &
  child=$!
  wait "$child"; rc=$?
  child=""
  result="$(cat "$out" 2>/dev/null)"
  if [ "$result" != go ] && [ "$result" != cancel ]; then
    log "Countdown box failed (${result:-no answer}), using the plain dialog."
    osascript -e "$DIALOG_SCRIPT" "$msg" "$delay" "$go_label" >"$out" 2>>"$LOG_FILE" &
    child=$!
    wait "$child"; rc=$?
    child=""
    result="$(cat "$out" 2>/dev/null)"
  fi
  rm -f "$out"

  if [ "$result" = cancel ]; then
    log "Cancelled from the dialog: $v."
    rm -f "$PID_FILE"
    exit 0
  fi
  if [ "$rc" -ne 0 ] || [ "$result" != go ]; then
    # No dialog possible (for example no one is logged in to the screen): plain wait.
    log "Dialog could not be shown, waiting ${delay}s without it."
    sleep "$delay" &
    child=$!
    wait "$child"
    child=""
  fi

  rm -f "$PID_FILE"
  trap - TERM INT

  if [ "$dry" = 1 ]; then
    log "Test run finished: would $v now."
    osascript -e 'display notification "Test run finished. Nothing happened." with title "When done"' 2>/dev/null
    exit 0
  fi

  if [ "$action" = shutdown ]; then
    log "Shutting down."
    if ! osascript -e 'tell application "System Events" to shut down' 2>>"$LOG_FILE"; then
      log "Shut down was not allowed (see README: Automation permission). Sleeping instead."
      pmset sleepnow >>"$LOG_FILE" 2>&1
      exit 0
    fi
    # If an app blocks the shut down (for example an unsaved document), we are
    # still running after a while. Sleep instead so the Mac does not stay on.
    sleep 180
    log "Still on 3 minutes after asking to shut down (an app probably said no). Sleeping instead."
    pmset sleepnow >>"$LOG_FILE" 2>&1
  else
    log "Sleeping."
    pmset sleepnow >>"$LOG_FILE" 2>&1
  fi
  exit 0
}

# ---------------------------------------------------------------- commands
cmd="${1:-}"
[ $# -gt 0 ] && shift

case "$cmd" in
  sleep|shutdown)
    delay=30 dry=0
    while [ $# -gt 0 ]; do
      case "$1" in
        --delay)   delay="$(parse_delay "${2:-}")" || { echo "Bad --delay value: ${2:-}" >&2; exit 2; }; shift 2 ;;
        --delay=*) delay="$(parse_delay "${1#--delay=}")" || { echo "Bad --delay value: ${1#--delay=}" >&2; exit 2; }; shift ;;
        --dry-run) dry=1; shift ;;
        *) echo "Unknown option: $1" >&2; exit 2 ;;
      esac
    done
    cancel_pending && log "Replaced an earlier countdown."
    nohup /bin/bash "$SELF" __worker "$cmd" "$delay" "$dry" >>"$LOG_FILE" 2>&1 &
    echo "$! $cmd $(( $(date +%s) + delay ))" >"$PID_FILE"
    note=""; [ "$dry" = 1 ] && note=" (test run, nothing will happen)"
    echo "Scheduled: Mac will $(verb "$cmd") in ${delay}s$note."
    echo "To stop it: click Cancel in the dialog, or run: bash \"$SELF\" cancel"
    ;;
  cancel)
    if cancel_pending; then echo "Cancelled. The Mac will stay on."; else echo "Nothing to cancel."; fi
    ;;
  status)
    if info="$(pending)"; then
      set -- $info
      left=$(( $3 - $(date +%s) )); [ "$left" -lt 0 ] && left=0
      echo "Pending: $(verb "$2") in about ${left}s."
    else
      echo "Nothing pending."
    fi
    ;;
  check)
    if osascript -e 'tell application "System Events" to get name' >/dev/null 2>&1; then
      echo "OK: shut down is allowed."
    else
      echo "NOT_ALLOWED: macOS has not allowed this app to control System Events, so shut down will fall back to sleep."
      echo "Fix: System Settings > Privacy & Security > Automation > turn on System Events for the app running Claude."
      exit 1
    fi
    ;;
  __worker)
    worker "$@"
    ;;
  *)
    sed -n '2,13p' "$SELF" | sed 's/^# \{0,1\}//'
    exit 2
    ;;
esac

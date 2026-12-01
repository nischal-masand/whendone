#!/bin/sh
# Sleeps or shuts down the Mac once every running Claude Code task has finished.
#   Claude Code hooks call:  whendone.sh busy|idle            (hook JSON on stdin)
#   You run:                 whendone.sh sleep|shutdown [--dry-run]
#   Options (environment):   WHENDONE_COUNTDOWN=30  WHENDONE_STALE_MINUTES=30
DIR="$HOME/Library/Application Support/whendone"
COUNTDOWN=${WHENDONE_COUNTDOWN:-30}
STALE=${WHENDONE_STALE_MINUTES:-30}

# A top-level string field of the hook JSON: plutil (macOS 12+), else a plain sed match
field() {
  printf '%s' "$json" | /usr/bin/plutil -extract "$1" raw -o - - 2>/dev/null ||
    printf '%s' "$json" | sed -n "s/.*\"$1\"[[:space:]]*:[[:space:]]*\"\([^\"]*\)\".*/\1/p"
}

case "$1" in
busy | idle)
  json=$(cat)
  id=$(field session_id | tr -cd 'A-Za-z0-9_-')
  [ -n "$id" ] || exit 0
  if [ "$1" = busy ]; then mkdir -p "$DIR" && field transcript_path >"$DIR/$id"; else rm -f "$DIR/$id"; fi
  exit 0
  ;;
sleep) label=Sleep ;;
shutdown) label='Shut down' ;;
*)
  echo 'usage: whendone.sh sleep|shutdown [--dry-run]' >&2
  exit 2
  ;;
esac
action=$1
dry=
[ "$2" = --dry-run ] && dry=1

# A session counts as running while its marker exists and the marker, its transcript or its
# subagent logs changed recently. The recency check drops interrupted or crashed sessions,
# which never fire Stop.
running() {
  n=0
  for m in "$DIR"/*; do
    [ -f "$m" ] || continue
    t=$(cat "$m")
    if [ -n "$(find "$m" "$t" "${t%.jsonl}" -type f -mmin -"$STALE" 2>/dev/null | head -n 1)" ]; then n=$((n + 1)); fi
  done
  echo "$n"
}

# Keep the Mac from idle-sleeping on its own while tasks still run (ends when this script does)
caffeinate -i -w $$ &
# Shutting down needs a one-time "allow Terminal to control System Events": ask now, while you're here
if [ "$action" = shutdown ] && [ -z "$dry" ]; then osascript -e 'tell application "System Events" to get name' >/dev/null; fi

echo "Activated: $label once all Claude Code tasks finish. Close this window or press Ctrl+C to cancel."
seen=
idle_since=
while :; do
  n=$(running)
  now=$(date +%s)
  if [ "$n" -gt 0 ]; then
    seen=1
    idle_since=
    msg="$n task(s) running..."
  elif [ -z "$seen" ]; then
    msg='Waiting for a Claude task to start...'
  else
    [ -n "$idle_since" ] || idle_since=$now
    left=$((COUNTDOWN - (now - idle_since)))
    [ "$left" -le 0 ] && break
    msg="All tasks done. $label in ${left}s"
  fi
  printf '\r[%s] %-50s' "$(date +%H:%M:%S)" "$msg"
  sleep 2
done

echo
if [ -n "$dry" ]; then
  echo "DRY RUN: would $action now."
  exit 0
fi
if [ "$action" = shutdown ]; then osascript -e 'tell application "System Events" to shut down'; else pmset sleepnow; fi

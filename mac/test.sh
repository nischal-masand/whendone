#!/bin/sh
# Self-check: drives the hooks and a --dry-run watcher in a temp HOME.
set -e
here=$(cd "$(dirname "$0")" && pwd)
export HOME=$(mktemp -d) WHENDONE_COUNTDOWN=2 WHENDONE_STALE_MINUTES=1 WHENDONE_NODIALOG=1
t="$HOME/abc.jsonl"; echo '{}' >"$t"
json="{\"session_id\":\"abc\",\"transcript_path\":\"$t\",\"hook_event_name\":\"Stop\"}"
hook() { printf '%s' "$json" | sh "$here/whendone.sh" "$1"; }
ok() { echo "ok: $1"; }
fail() { echo "FAIL: $1"; exit 1; }
marker="$HOME/Library/Application Support/whendone/abc"
# true if the watcher (pid $1) exits within $2 seconds
exits_within() { i=0; while kill -0 "$1" 2>/dev/null; do i=$((i + 1)); [ "$i" -gt "$2" ] && return 1; sleep 1; done; return 0; }

hook busy; [ "$(cat "$marker")" = "$t" ] && ok 'busy hook writes marker' || fail 'busy hook writes marker'
sh "$here/whendone.sh" sleep --dry-run >"$HOME/normal.txt" & p=$!
exits_within $p 5 && fail 'watcher waits while a task runs' || ok 'watcher waits while a task runs'
hook idle; [ ! -e "$marker" ] && ok 'idle hook removes marker' || fail 'idle hook removes marker'
exits_within $p 10 && ok 'watcher fires after task finishes' || fail 'watcher fires after task finishes'
grep -q 'DRY RUN: would sleep' "$HOME/normal.txt" && ok 'dry run does not act' || fail 'dry run does not act'

hook busy
sh "$here/whendone.sh" sleep --dry-run >/dev/null & p=$!
exits_within $p 4 && fail 'watcher sees the running task' || ok 'watcher sees the running task'
old=$(date -v-5M +%Y%m%d%H%M 2>/dev/null || date -d '-5 min' +%Y%m%d%H%M)
touch -t "$old" "$marker" "$t"
exits_within $p 10 && ok 'stale transcript counts as finished' || fail 'stale transcript counts as finished'

# Countdown box (or, with no screen, the console fallback): a task starting again stops the countdown
hook busy
WHENDONE_NODIALOG= WHENDONE_COUNTDOWN=10 sh "$here/whendone.sh" sleep --dry-run >"$HOME/box.txt" & p=$!
exits_within $p 3 && fail 'watcher with the countdown box sees the running task' || ok 'watcher with the countdown box sees the running task'
hook idle; sleep 4; hook busy
exits_within $p 9 && fail 'a task starting again closes the countdown box' || ok 'a task starting again closes the countdown box'
hook idle
exits_within $p 18 && ok 'countdown box ends the wait when its time runs out' || fail 'countdown box ends the wait when its time runs out'
grep -q 'DRY RUN: would sleep' "$HOME/box.txt" && ok 'countdown box run does not act' || fail 'countdown box run does not act'

# The box's own buttons, clicked by countdown.js's test hook (macOS only)
if command -v osascript >/dev/null 2>&1; then
  r=$(osascript -l JavaScript "$here/countdown.js" sleep 5 'Sleep now' '' cancel 2>/dev/null)
  [ "$r" = cancel ] && ok 'Cancel button cancels' || fail "Cancel button cancels (got: $r)"
  r=$(osascript -l JavaScript "$here/countdown.js" sleep 5 'Sleep now' '' go 2>/dev/null)
  [ "$r" = go ] && ok 'Sleep now button goes' || fail "Sleep now button goes (got: $r)"
  r=$(osascript -l JavaScript "$here/countdown.js" sleep 5 'Sleep now' '' return 2>/dev/null)
  [ "$r" = cancel ] && ok 'Return cancels (Cancel is the default)' || fail "Return cancels (got: $r)"
  r=$(osascript -l JavaScript "$here/countdown.js" sleep 5 'Sleep now' '' escape 2>/dev/null)
  [ "$r" = cancel ] && ok 'Escape cancels' || fail "Escape cancels (got: $r)"
fi

sh "$here/whendone.sh" sleep --dry-run >/dev/null & p=$!
exits_within $p 6 && fail 'never fires without a task' || ok 'never fires without a task'
kill $p 2>/dev/null || true
echo 'ALL PASSED'

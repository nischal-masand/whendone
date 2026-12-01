#!/bin/sh
# Self-check: drives the hooks and a --dry-run watcher in a temp HOME.
set -e
here=$(cd "$(dirname "$0")" && pwd)
export HOME=$(mktemp -d) WHENDONE_COUNTDOWN=2 WHENDONE_STALE_MINUTES=1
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

sh "$here/whendone.sh" sleep --dry-run >/dev/null & p=$!
exits_within $p 6 && fail 'never fires without a task' || ok 'never fires without a task'
kill $p 2>/dev/null || true
echo 'ALL PASSED'

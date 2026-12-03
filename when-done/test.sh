#!/bin/sh
# Self-check for power.sh's backup: it waits while Claude writes its transcript, starts the
# countdown once Claude goes quiet, and cancel stops it. Uses a temp HOME and --dry-run, so it
# never sleeps or shuts down. Takes about 2 minutes (the idle check counts whole minutes).
#   sh when-done/test.sh
set -u
here="$(cd "$(dirname "$0")" && pwd)"
power="$here/scripts/power.sh"
tmp="$(mktemp -d 2>/dev/null || mktemp -d -t wdtest)"
export HOME="$tmp" CLAUDE_CONFIG_DIR="$tmp/claude" WHEN_DONE_POLL=2
log="$tmp/Library/Logs/when-done.log"
t="$CLAUDE_CONFIG_DIR/projects/p/session.jsonl"
mkdir -p "$(dirname "$t")" && : >"$t"
fail=0
check() { if [ "$1" = 0 ]; then echo "ok: $2"; else echo "FAIL: $2"; fail=1; fi; }
in_log() { grep -q "$1" "$log" 2>/dev/null; }

bash "$power" backup sleep --idle 2 --delay 3 --dry-run >/dev/null; check $? 'backup arms'
i=0; while [ $i -lt 20 ]; do touch "$t"; sleep 1; i=$((i + 1)); done  # Claude busy for 20 s
in_log 'starting the countdown'; [ $? != 0 ]; check $? 'backup waits while Claude writes'
i=0; while [ $i -lt 200 ] && ! in_log 'Test run finished'; do sleep 1; i=$((i + 1)); done
in_log 'Test run finished'; check $? 'quiet Claude starts the countdown'

if ps -p $$ -o command= >/dev/null 2>&1; then  # status and cancel need ps -o: macOS and Linux, not Git Bash
  touch "$t"
  bash "$power" backup shutdown --idle 2 --dry-run >/dev/null
  bash "$power" status | grep -q 'Backup armed'; check $? 'status shows the backup'
  bash "$power" cancel | grep -q 'Cancelled'; check $? 'cancel stops the backup'
  bash "$power" status | grep -q 'Nothing pending'; check $? 'nothing left after cancel'
fi

rm -rf "$tmp"
[ $fail = 0 ] && echo 'ALL PASSED'
exit $fail

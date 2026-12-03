# whendone for macOS

**Status:** built in `mac/` (plugin `whendone-mac`). The self-check passes in Git Bash; GitHub Actions runs it on real macOS on every push. Tested by hand on a real Mac on 3 and 4 Dec 2026: every step passes. See [Results on a real Mac](#results-on-a-real-mac-3-dec-2026).

## Test it on your Mac

The Mac version is on the branch `mac-version` until it passes this test, so the live plugin and website don't change yet.

1. In Terminal, get the branch and install the Mac plugin from that folder:
   ```sh
   git clone -b mac-version https://github.com/nischal-masand/whendone.git ~/whendone
   claude plugin marketplace add ~/whendone
   claude plugin install whendone-mac@whendone
   ```
   Restart Claude Code.

   **Already have `~/whendone` from an earlier test?** Update it instead, and reinstall: the plugin's version number hasn't changed, so `claude plugin update` would keep the old copy.
   ```sh
   cd ~/whendone && git pull
   git config user.email 255936256+nischal-masand@users.noreply.github.com
   claude plugin uninstall whendone-mac@whendone
   claude plugin install whendone-mac@whendone
   ```
   Restart Claude Code. The second line makes your commits in this folder use your private GitHub address.
2. Optional dry run first, which never sleeps the Mac: `sh ~/whendone/mac/test.sh` should end with `ALL PASSED`. Four countdown boxes flash up and close by themselves; that is the test clicking Cancel and Sleep now, then pressing Return and Escape.
3. Send Claude a prompt. While it works, `ls ~/Library/"Application Support"/whendone` shows one file; once the reply is done, it is gone.
4. Start a longer task, then type `/whendone-sleep` in that session. A Terminal window opens with "Activated: Sleep once all Claude Code tasks finish." and shows "1 task(s) running...". When the task is done, a box appears on top: "Your Mac will sleep in 30 seconds", counting down, with **Sleep now** and **Cancel**. The Mac sleeps when it reaches zero.
   - **Cancel** is the highlighted (blue) default, so pressing Return or Escape cancels too. Click it: the Mac stays on and the watcher stops.
   - Send Claude another prompt while the box is counting: the box closes and the watcher waits again.
5. Close the Terminal window during a countdown: nothing happens (that is the cancel).
6. `/whendone-shutdown`: macOS asks once to let Terminal control System Events. Allow it, and the Mac shuts down after the countdown. With an unsaved document open, the app should be able to stop the shutdown.
7. `/whendone-sleep push` in a git project: Claude commits and pushes the work first, says the commit hash, then the watcher starts. No GitHub sign-in on this Mac? Use a local stand-in remote:
   ```sh
   git init --bare ~/push-test.git && git clone ~/push-test.git ~/push-test && cd ~/push-test && echo hello > note.txt
   ```
   Open Claude Code in `~/push-test` and type `/whendone-sleep push`. Afterwards `git -C ~/push-test.git log --oneline` shows the commit, which means the push worked.
8. Double-click `Sleep when done.command` in `~/whendone/mac` in Finder: the same Terminal window opens.

Tell Claude what you saw at each step, especially anything that differs.

## Results on a real Mac (3 Dec 2026)

MacBook with Apple silicon, macOS 27.0.1, Claude Code 2.1.317, whendone-mac 1.1.0. Retested on 4 Dec after updating with `git pull` and reinstalling: the update steps worked, and the self-check passed all 16 checks.

| Step | Result | What we saw |
| --- | --- | --- |
| 1. Clone and install | Pass | Installed 1.1.0 from `~/whendone`. The `.command` files and scripts kept their executable bit in the installed copy. |
| 2. Self-check | Pass | `sh mac/test.sh` ended with `ALL PASSED` (12 checks, about 50 s). The countdown box showed on screen once during it. |
| 3. Busy files | Pass | One file per working chat in `~/Library/Application Support/whendone`, gone once its reply finished. Chats that were already open before the install also started writing them. |
| 4. Watcher, box, sleep | Pass | The watcher waited for both chats that were working, then the box came up on top, counting down every second, with **Sleep now** as the highlighted default. The Mac slept at zero (`pmset -g log`: "Software Sleep"). |
| 4. Cancel in the box | Pass (4 Dec) | Clicking Cancel kept the Mac on. But with Cancel first, no button was blue and Return did nothing: macOS gives a button named Cancel the Escape key and no button Return. Fixed: Cancel now gets Return (blue default) and a hidden helper keeps Escape. |
| 4. New prompt during the countdown | Pass (4 Dec) | Sending Claude a message while the box was counting closed the box at once. The watcher went back to waiting, and the box came back after the reply. |
| 5. Close the Terminal window | Pass | The box closed, the watcher and `caffeinate` stopped, and the Mac stayed on. |
| 6. `/whendone-shutdown` | Pass (4 Dec) | Reported by you: the System Events prompt appeared once, and the Mac shut down after the countdown. |
| 7. `/whendone-sleep push` | Pass (4 Dec) | Reported by you: run against the stand-in remote at `~/push-test`; Claude committed and pushed, then the watcher started. |
| 8. Double-click the launcher | Pass | `Sleep when done.command` opened the watcher: "Waiting for a Claude task to start...". |

Notes:

- A key press or trackpad touch in the first couple of seconds after the screen goes dark wakes the Mac straight back up. That is macOS, not the watcher.
- The Mac also sleeps on its own when the lid is closed, whatever the watcher is doing.

---

## The original guide

Everything needed to make the Mac version of whendone: what to build, the draft files, the traps, and how to test it.

## Short answers

- **Do you need a Mac to build it?** No. All of it can be written on Windows. The logic can be tested here in Git Bash and on GitHub's macOS runners (real macOS, in the cloud). Only a short final check needs a real Mac: does it actually sleep and shut down, does the Terminal window open, and does the one-time permission prompt appear. Borrow a Mac for 10 minutes, or rent a cloud Mac by the hour (MacinCloud, Scaleway, AWS EC2 Mac).
- **Can Claude build it?** Yes, end to end: the files below, a GitHub Actions test on macOS, the installer change, and the README and landing page copy.

## How the Windows version works

| Piece | File | Job |
| --- | --- | --- |
| Hooks | `hooks/hooks.json` | `UserPromptSubmit` marks a session busy. `Stop`, `StopFailure` and `SessionEnd` mark it idle. Each runs `autoshutdown.ps1 busy\|idle` with the hook JSON on stdin. |
| Markers | `%LOCALAPPDATA%\claude-autoshutdown\<session_id>` | One file per busy session, holding its transcript path. |
| Watcher | `autoshutdown.ps1 -Action Sleep\|Shutdown` | Runs in its own console window. A session counts as running while its marker exists and its transcript (or subagent logs) changed in the last 30 min. The watcher acts only after it has seen a task run. Once nothing is running it counts down 30 s, then sleeps or shuts down. |
| Launchers | `Sleep when done.cmd`, `Shutdown when done.cmd` | Double-click to open the watcher window. |
| Skills | `/whendone-sleep`, `/whendone-shutdown` | Claude runs the launcher, which opens the window and returns. |
| Installer | `bin/install.js` (`npx whendone`) | Adds the marketplace and installs the plugin. |
| Test | `test.ps1` | Dry-run self-check that never sleeps the PC. |

## What each piece becomes on a Mac

| Windows | macOS |
| --- | --- |
| PowerShell script | POSIX `sh` script, `whendone.sh`. Write plain `sh`: the Mac's bash is 3.2, and zsh is only the login shell. |
| Markers in `%LOCALAPPDATA%\claude-autoshutdown` | `~/Library/Application Support/whendone` |
| `ConvertFrom-Json` on the hook input | `plutil -extract session_id raw -o - -` (built in since macOS 12). Fall back to `sed` on older Macs. macOS 15 also ships `jq`, but don't rely on it. |
| `LastWriteTime -gt $cutoff` | `find <paths> -type f -mmin -30` (avoid `stat`: its flags differ between macOS and Linux) |
| Console window from a `.cmd` | A `.command` file opens in Terminal. The skill runs `open -a Terminal "<file>.command"`. |
| Sleep: `SetSuspendState` | `pmset sleepnow` (no sudo needed) |
| Shut down: `shutdown.exe /s /t 0` | `osascript -e 'tell application "System Events" to shut down'`. Apps with unsaved work can still stop it, as on Windows. macOS asks once to let Terminal control System Events. Avoid `sudo shutdown -h now`: it needs your password. |
| Close the window or Ctrl+C to cancel | Same. Closing a Terminal window kills the script. |
| `\r` countdown line | `printf '\r...'` |
| Hook command `powershell.exe` | `/bin/sh` with `args` (exec form, no shell parsing) |

## Recommended layout: a second plugin in the same marketplace

Claude Code hooks have no OS filter. In exec form (`command` + `args`, which the Windows plugin uses), `powershell.exe` doesn't exist on a Mac, so every prompt would log a hook error. Shell form runs `sh -c` on a Mac but Git Bash on Windows, and falls back to PowerShell when Git Bash is missing. That makes one hook line for both systems fragile. Keep the working Windows plugin as it is and add a Mac plugin next to it:

```
whendone/
  .claude-plugin/marketplace.json   lists both plugins
  .claude-plugin/plugin.json        Windows plugin (unchanged)
  autoshutdown.ps1, *.cmd, hooks/, skills/   Windows (unchanged)
  mac/
    .claude-plugin/plugin.json
    hooks/hooks.json
    whendone.sh
    Sleep when done.command
    Shutdown when done.command
    skills/whendone-sleep/SKILL.md
    skills/whendone-shutdown/SKILL.md
    test.sh
  .github/workflows/mac.yml
  .gitattributes
```

Mac users install `whendone-mac@whendone`, and the slash commands keep the same names. Since the Windows plugin's source is `./`, it also carries the `mac/` folder as extra files. That's harmless, though moving the Windows plugin into `windows/` later would make it tidier.

`.claude-plugin/marketplace.json`:

```json
{
  "name": "whendone",
  "description": "Marketplace for the whendone plugin.",
  "owner": { "name": "nischal-masand" },
  "plugins": [
    { "name": "whendone", "description": "Sleep or shut down Windows once every running Claude Code task has finished.", "source": "./" },
    { "name": "whendone-mac", "description": "Sleep or shut down a Mac once every running Claude Code task has finished.", "source": "./mac" }
  ]
}
```

## Draft files

### `mac/.claude-plugin/plugin.json`

```json
{
  "name": "whendone-mac",
  "version": "1.0.0",
  "description": "Sleep or shut down a Mac once every running Claude Code task has finished."
}
```

### `mac/hooks/hooks.json`

```json
{
  "description": "Marks Claude Code sessions as working or finished for the sleep/shutdown-when-done watcher",
  "hooks": {
    "UserPromptSubmit": [{ "hooks": [{ "type": "command", "command": "/bin/sh", "args": ["${CLAUDE_PLUGIN_ROOT}/whendone.sh", "busy"], "async": true, "timeout": 30 }] }],
    "Stop": [{ "hooks": [{ "type": "command", "command": "/bin/sh", "args": ["${CLAUDE_PLUGIN_ROOT}/whendone.sh", "idle"], "async": true, "timeout": 30 }] }],
    "StopFailure": [{ "hooks": [{ "type": "command", "command": "/bin/sh", "args": ["${CLAUDE_PLUGIN_ROOT}/whendone.sh", "idle"], "async": true, "timeout": 30 }] }],
    "SessionEnd": [{ "hooks": [{ "type": "command", "command": "/bin/sh", "args": ["${CLAUDE_PLUGIN_ROOT}/whendone.sh", "idle"], "async": true, "timeout": 30 }] }]
  }
}
```

### `mac/whendone.sh`

```sh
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
```

### `mac/Sleep when done.command` and `mac/Shutdown when done.command`

```sh
#!/bin/sh
exec /bin/sh "$(dirname "$0")/whendone.sh" sleep
```

The Shutdown launcher is the same with `shutdown` in place of `sleep`.

### `mac/skills/whendone-sleep/SKILL.md`

````markdown
---
name: whendone-sleep
description: "Put the Mac to sleep once every running Claude Code task has finished (macOS)."
disable-model-invocation: true
---

Run this command once. It opens the watcher in its own Terminal window and returns at once:

```sh
open -a Terminal "${CLAUDE_PLUGIN_ROOT}/Sleep when done.command"
```

Then reply in one line: the Mac will sleep about 30 seconds after all Claude tasks finish, this one included, and closing the Terminal window cancels it. Do nothing else. If the call is not allowed or fails, say so and that nothing was activated.
````

The shutdown skill is the same with "Shutdown when done.command" and "shut down" in its wording.

### `mac/test.sh`

This runs on macOS and in Git Bash on Windows. It never sleeps or shuts anything down.

```sh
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
```

On Windows (Git Bash), `caffeinate` doesn't exist. The watcher just prints one "not found" line and carries on, so the test still runs.

### `.github/workflows/mac.yml`: real macOS tests without a Mac

```yaml
name: mac
on: [push, pull_request]
jobs:
  test:
    runs-on: macos-latest
    steps:
      - uses: actions/checkout@v4
      - run: sh mac/test.sh
```

This runs the self-check on real macOS on every push: the real `plutil`, `find`, BSD `date` and `touch`, and `caffeinate`. It's free for public repositories; private ones use your included Actions minutes.

### Installer (`bin/install.js`) and `package.json`

```js
const plugin = process.platform === 'darwin' ? 'whendone-mac' : 'whendone'
if (run(`claude plugin install ${plugin}@whendone`) !== 0) process.exit(1)
console.log('\nInstalled. Restart Claude Code, then type /whendone-sleep or /whendone-shutdown in any session.')
```

In `package.json`, change `"os": ["win32"]` to `"os": ["win32", "darwin"]` and add `"macos"` to the keywords, or `npx whendone` refuses to install on a Mac.

### `.gitattributes`

```
*.sh       text eol=lf
*.command  text eol=lf
```

## Traps

1. **The executable bit.** A `.command` file only opens in Terminal if it's executable, and Windows doesn't record that. Mark the files once before committing; Git keeps the mode, and Claude Code's install (a git clone) restores it on the Mac:
   ```
   git add --chmod=+x "mac/Sleep when done.command" "mac/Shutdown when done.command" mac/whendone.sh mac/test.sh
   ```
2. **Line endings.** A script saved with Windows line endings fails on a Mac with confusing errors. That's what the `.gitattributes` above prevents.
3. **The Mac falls asleep on its own mid-task.** With default energy settings, an idle Mac can sleep while Claude is still working, and the task stops. The `caffeinate -i -w $$` line keeps it awake until the watcher itself puts it to sleep. The Windows version could use the same idea.
4. **Closing a MacBook's lid** sleeps it no matter what, unless it's on power with an external display.
5. **Shutdown permission.** The first shutdown makes macOS ask to "allow Terminal to control System Events". The script triggers that question when you activate it, so it doesn't sit waiting at 3 am. If someone clicks "Don't Allow", re-enable it in System Settings > Privacy & Security > Automation. Sleep (`pmset`) needs no permission.
6. **Gatekeeper.** Installing through Claude Code (git) is fine. A `.command` file from a downloaded zip carries a quarantine flag, and macOS blocks it on double-click; right-click > Open gets past it once.
7. **Older Macs.** `plutil ... raw` needs macOS 12 (2021) or later; older systems use the `sed` fallback. This is fine for these simple fields.
8. **Check on a real Mac before relying on these:** does the System Events `shut down` call show a confirmation dialog on the current macOS? (Sources disagree.) Does `pmset sleepnow` sleep while `caffeinate -i` runs? (It should: `-i` only blocks idle sleep.)

## Final check on a real Mac (about 10 minutes)

1. `claude plugin marketplace add nischal-masand/whendone`, then `claude plugin install whendone-mac@whendone`, then restart Claude Code.
2. Send a prompt. A marker appears in `~/Library/Application Support/whendone`. When the reply finishes, it's gone again.
3. Run `/whendone-sleep` in a session with a long task running. A Terminal window opens with "Activated: Sleep ...", shows "1 task(s) running...", then counts down 30 s. The Mac sleeps.
4. Same with `/whendone-shutdown`: accept the permission prompt once, then check that it shuts down. With unsaved work open, the app should be able to stop it.
5. Closing the Terminal window during the countdown cancels it.
6. Double-click `Sleep when done.command` in Finder, from the plugin folder in `~/.claude/plugins/cache/whendone/whendone-mac/<version>/`.

## Before shipping

- README: an "Install on Mac" section. The title and the plugin descriptions currently say Windows only.
- Landing page: mention the Mac, and show `/whendone-sleep` working on both.
- Version bumps: `mac/.claude-plugin/plugin.json` and `package.json`.
- `npm publish` again so `npx whendone` picks the right plugin per OS.

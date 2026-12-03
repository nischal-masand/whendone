# whendone

A Claude Code plugin that puts the computer to sleep or shuts it down once every running Claude Code task has finished. Windows and macOS.

Website: https://whendone.vercel.app

## How it works
- Plugin hooks mark each session as running when you send a prompt (`UserPromptSubmit`) and as finished when Claude stops (`Stop`, `StopFailure` for API errors, `SessionEnd`). The markers live in `%LOCALAPPDATA%\claude-autoshutdown` on Windows and in `~/Library/Application Support/whendone` on a Mac.
- When you activate it, a watcher window waits until no session is running, then counts down 30 s and acts. If a task starts again during the countdown, it goes back to waiting. The countdown shows in a box that stays on top, with **Sleep now** (or **Shut down now**) and **Cancel**.
- A session whose transcript hasn't changed for 30 min counts as finished. This catches interrupted or crashed sessions, which never fire `Stop`.
- It only acts after it has seen at least one task running since you activated it. Activating from inside Claude counts that session too, so activating with nothing else running sleeps the computer about 30 seconds later.

## Install
```sh
npx whendone
```
Run it in PowerShell or Terminal, then restart Claude Code. It adds this repo as a plugin marketplace and installs the plugin for your system.

Without npm, run these instead:
```sh
claude plugin marketplace add nischal-masand/whendone
claude plugin install whendone@whendone        # Windows
claude plugin install whendone-mac@whendone    # macOS
```

The two are separate plugins in this one marketplace: the Windows plugin is the repo root, the Mac plugin is `mac/`. Their hooks call PowerShell and `sh` respectively, and Claude Code can't limit a hook to one system.

To work on a local copy, add the folder itself as the marketplace (`claude plugin marketplace add <path>`). The plugin runs from a copy in `~/.claude/plugins/cache`, so after editing files, bump `version` in the plugin's `.claude-plugin/plugin.json` and run `claude plugin update whendone@whendone` (or `whendone-mac@whendone`).

## Use
- In any Claude Code session: `/whendone-sleep` or `/whendone-shutdown`. You can queue it behind a running task in the same session.
- Add `push` to commit and push the work first (`/whendone-sleep push`), or `commit` to commit without pushing. Claude saves the repo of the working folder when the command runs, so queue it behind your last prompt. It never force-pushes and leaves out files that look like secrets.
- Or double-click **Sleep when done** / **Shutdown when done**: the `.cmd` files in this folder on Windows, the `.command` files in `mac/` on a Mac.
- To cancel, click **Cancel** in the countdown box, close the watcher window, or press Ctrl+C in it.

Windows options: `autoshutdown.ps1 -Action Sleep|Shutdown -CountdownSeconds 30 -StaleMinutes 30 -DryRun -NoDialog` (`-NoDialog` keeps the countdown in the console)

Mac options: `mac/whendone.sh sleep|shutdown [--dry-run]`, with `WHENDONE_COUNTDOWN=30`, `WHENDONE_STALE_MINUTES=30` and `WHENDONE_NODIALOG=1` (countdown in the Terminal window instead of a box) in the environment.

`-DryRun` / `--dry-run` prints what it would do instead of doing it.

## On a Mac
- The watcher opens in Terminal. While it waits it runs `caffeinate -i`, so the Mac doesn't fall asleep on its own before the tasks finish. Closing a MacBook's lid still sleeps it.
- Sleep uses `pmset sleepnow` and needs no permission. Shutdown asks System Events to shut down: the first time, macOS asks to let Terminal control System Events. The watcher asks when you activate it, not when it acts. If it was declined, allow it in System Settings > Privacy & Security > Automation. Apps with unsaved work can still stop the shutdown.
- Needs macOS 12 or later for its JSON parsing (`plutil`). Older versions fall back to `sed`.

## Tests
- `test.ps1` (Windows) and `sh mac/test.sh` (macOS, also runs in Git Bash) drive the hooks and a dry-run watcher. They never sleep or shut down the computer.
- GitHub Actions runs both on every push (`.github/workflows/test.yml`).

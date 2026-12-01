# whendone (Windows)

A Claude Code plugin that puts the PC to sleep or shuts it down once every running Claude Code task has finished.

Website: https://whendone.vercel.app

## How it works
- Plugin hooks mark each session as running when you send a prompt (`UserPromptSubmit`) and as finished when Claude stops (`Stop`, `StopFailure` for API errors, `SessionEnd`). The markers live in `%LOCALAPPDATA%\claude-autoshutdown`.
- When you activate it, a watcher window waits until no session is running, then counts down 30 s and acts. If a task starts again during the countdown, it goes back to waiting.
- A session whose transcript hasn't changed for 30 min counts as finished. This catches interrupted or crashed sessions, which never fire `Stop`.
- It only acts after it has seen at least one task running since you activated it. Activating from inside Claude counts that session too, so activating with nothing else running sleeps the PC about 30 seconds later.

## Install
```powershell
npx whendone
```
Then restart Claude Code. The command adds this repo as a plugin marketplace and installs the plugin from it.

Without npm, run these instead:
```powershell
claude plugin marketplace add nischal-masand/whendone
claude plugin install whendone@whendone
```

To work on a local copy, add the folder itself as the marketplace (`claude plugin marketplace add <path>`). The plugin runs from a copy in `~/.claude/plugins/cache`, so after editing files, bump `version` in `.claude-plugin/plugin.json` and run `claude plugin update whendone@whendone`.

## Use
- In any Claude Code session: `/whendone-sleep` or `/whendone-shutdown`. You can queue it behind a running task in the same session.
- Or double-click **Sleep when done.cmd** / **Shutdown when done.cmd** in this folder.
- To cancel, close the watcher window or press Ctrl+C in it.

Options: `autoshutdown.ps1 -Action Sleep|Shutdown -CountdownSeconds 30 -StaleMinutes 30 -DryRun`

`-DryRun` prints what it would do instead of doing it. `test.ps1` runs a self-check and never sleeps or shuts down the PC.

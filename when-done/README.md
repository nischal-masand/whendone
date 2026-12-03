# when-done

Let Claude finish the job, save your work to git if you want, then put your Mac to sleep or shut it down. Good for long tasks you start before leaving your desk or going to bed.

## Use

Type one of these in Claude Code, either with a task or after one:

| You type | What happens |
| --- | --- |
| `/when-done:sleep` | Claude finishes, asks once about git, then the Mac sleeps |
| `/when-done:shutdown` | Same, but the Mac shuts down |
| `/when-done:sleep push` | Commit and push, then sleep. No questions. |
| `/when-done:sleep commit` | Commit only (no push), then sleep |
| `/when-done:shutdown no-git` | Leave git alone, just shut down |
| `/when-done:sleep push 2m` | Two-minute countdown instead of 30 seconds |
| `/when-done:sleep test` | Practice run: does everything except the actual sleep |

You can also add the task itself: `/when-done:sleep push fix the broken links on the about page`.

Claude asks any questions right away, while you're still there. After that it works on its own until the end.

## The countdown

When Claude is done, a small box appears: "Your Mac will sleep in 30 seconds", counting down every second, with a **Cancel** button. Click Cancel to keep the Mac on, or tell Claude "cancel".

**Backup if Claude gets stuck.** Claude starts the sleep or shut down itself at the end, so a question or a permission prompt partway through would otherwise leave the Mac on all night. A backup is armed as soon as the questions at the start are answered: if Claude writes nothing for 30 minutes, the same countdown starts anyway. Cancel works the same way.

## Git

- Commits everything on the branch you're on, with a message describing the work.
- Leaves out files that look like secrets (`.env`, keys, passwords) and anything over 50 MB.
- Never force-pushes, never pulls or merges. If the push fails, the commit stays on your Mac.
- If the folder isn't a git project, git is skipped.

## Shut down needs one permission

The first time you use `/when-done:shutdown`, macOS may ask to let Claude control "System Events". Click **OK**. Without it, the Mac sleeps instead of shutting down.

To change it later: System Settings > Privacy & Security > Automation.

If an app has unsaved work and blocks the shut down, the Mac goes to sleep after 3 minutes instead of staying on.

## Install

For now it lives on the `mac-version` branch of this repo:

```bash
git clone -b mac-version https://github.com/nischal-masand/whendone.git ~/whendone
```

```bash
claude plugin marketplace add ~/whendone
```

```bash
claude plugin install when-done@whendone
```

Then start a new Claude Code session.

## Files

- `skills/sleep`, `skills/shutdown`: the two commands
- `reference/workflow.md`: the steps Claude follows
- `scripts/power.sh`: the countdown, sleep and shut down. Run it with no arguments for help.
- `scripts/countdown.js`: the countdown box. If it can't open, power.sh shows a plain box instead.
- Log of every run: `~/Library/Logs/when-done.log`

macOS only.

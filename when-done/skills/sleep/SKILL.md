---
name: sleep
description: Put this Mac to sleep once Claude has finished the current work, after an optional git commit and push. Runs only when the user types /when-done:sleep.
argument-hint: "[push | commit | no-git] [delay e.g. 2m] [test] [task to finish first]"
disable-model-invocation: true
allowed-tools: Read, Bash(bash ${CLAUDE_PLUGIN_ROOT}/scripts/power.sh *), Bash(git rev-parse *), Bash(git status), Bash(git status *), Bash(git diff *), Bash(git log *), Bash(git branch *), Bash(git remote *), Bash(git add *), Bash(git reset *), Bash(git commit *), Bash(git push), Bash(git push *)
---

# When done: sleep

- Action: **sleep**
- What the user typed after the command: $ARGUMENTS
- Power script: `${CLAUDE_PLUGIN_ROOT}/scripts/power.sh`

Read `${CLAUDE_PLUGIN_ROOT}/reference/workflow.md` now and follow it exactly, with the action, arguments and script above.

If either path above still shows `${CLAUDE_PLUGIN_ROOT}` instead of a real folder, find the files with Glob (`**/when-done/scripts/power.sh` and `**/when-done/reference/workflow.md` under `~/.claude/plugins`) and use those.

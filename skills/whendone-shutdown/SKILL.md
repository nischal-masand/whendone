---
name: whendone-shutdown
description: "Shut down the PC once every running Claude Code task has finished (Windows). Add push or commit to save the work to git first."
argument-hint: "[push | commit]"
disable-model-invocation: true
allowed-tools: Read, Bash(git rev-parse *), Bash(git status), Bash(git status *), Bash(git diff *), Bash(git add -A), Bash(git reset -q -- *), Bash(git commit *), Bash(git push), Bash(git push -u origin HEAD)
---

Arguments: $ARGUMENTS

If the arguments include `push` or `commit`, first follow `${CLAUDE_PLUGIN_ROOT}/git.md`.

Then run this PowerShell command once. It opens the watcher in its own window and returns at once:

```powershell
Start-Process -FilePath "${CLAUDE_PLUGIN_ROOT}/Shutdown when done.cmd"
```

Then reply in one line: the PC will shut down about 30 seconds after all Claude tasks finish, this one included, with a countdown box and a Cancel button first, and closing the watcher window also cancels it. Do nothing else. If the call is not allowed or fails, say so and that nothing was activated.

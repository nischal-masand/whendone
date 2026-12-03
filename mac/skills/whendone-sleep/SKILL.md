---
name: whendone-sleep
description: "Put the Mac to sleep once every running Claude Code task has finished (macOS). Add push or commit to save the work to git first."
argument-hint: "[push | commit]"
disable-model-invocation: true
allowed-tools: Read, Bash(git rev-parse *), Bash(git status), Bash(git status *), Bash(git diff *), Bash(git add -A), Bash(git reset -q -- *), Bash(git commit *), Bash(git push), Bash(git push -u origin HEAD)
---

Arguments: $ARGUMENTS

If the arguments include `push` or `commit`, first follow `${CLAUDE_PLUGIN_ROOT}/git.md`.

Then run this command once. It opens the watcher in its own Terminal window and returns at once:

```sh
open -a Terminal "${CLAUDE_PLUGIN_ROOT}/Sleep when done.command"
```

Then reply in one line: the Mac will sleep about 30 seconds after all Claude tasks finish, this one included, with a countdown box and a Cancel button first, and closing the Terminal window also cancels it. Do nothing else. If the call is not allowed or fails, say so and that nothing was activated.

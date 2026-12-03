---
name: whendone-shutdown
description: "Shut down the PC once every running Claude Code task has finished (Windows)."
disable-model-invocation: true
---

Run this PowerShell command once. It opens the watcher in its own window and returns at once:

```powershell
Start-Process -FilePath "${CLAUDE_PLUGIN_ROOT}/Shutdown when done.cmd"
```

Then reply in one line: the PC will shut down about 30 seconds after all Claude tasks finish, this one included, with a countdown box and a Cancel button first, and closing the watcher window also cancels it. Do nothing else. If the call is not allowed or fails, say so and that nothing was activated.

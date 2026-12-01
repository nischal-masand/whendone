---
name: whendone-shutdown
description: "Shut down the Mac once every running Claude Code task has finished (macOS)."
disable-model-invocation: true
---

Run this command once. It opens the watcher in its own Terminal window and returns at once:

```sh
open -a Terminal "${CLAUDE_PLUGIN_ROOT}/Shutdown when done.command"
```

Then reply in one line: the Mac will shut down about 30 seconds after all Claude tasks finish, this one included, and closing the Terminal window cancels it. The first time, macOS asks to let Terminal control System Events; that has to be allowed. Do nothing else. If the call is not allowed or fails, say so and that nothing was activated.

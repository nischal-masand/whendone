#!/bin/sh
# Double-click to open the watcher in Terminal: the Mac shuts down once every Claude Code task has finished.
exec /bin/sh "$(dirname "$0")/whendone.sh" shutdown

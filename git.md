# Save the work to git first

The user typed `push` or `commit` after `/whendone-sleep` or `/whendone-shutdown`. Do this now, for the repo of the working folder, before starting the watcher. Ask nothing: the user may already have walked away.

1. `git rev-parse --is-inside-work-tree`. Not a repo: skip git.
2. `git status --porcelain`. No changes and nothing waiting to push: skip git.
3. `git add -A`. Then check `git diff --cached --name-only` and unstage anything that looks secret with `git reset -q -- <file>`: `.env*`, `*.pem`, `*.key`, `*.p12`, `id_rsa*`, `credentials*`, `secrets*`, `service-account*.json`, and any file over 50 MB.
4. Commit on the current branch with `-m` flags: a subject under 72 characters saying what changed, then a short body. Follow any commit attribution rules you have. Never use `--no-verify`; if a hook fails, don't commit.
5. Only for `push`: `git push` if the branch has an upstream, else `git push -u origin HEAD` if there is an `origin` remote, else skip. Never force-push, pull, merge or rebase. If the push is rejected, leave the commit where it is.

Git problems never stop the watcher from starting. In your one-line reply, add the commit's short hash and whether it was pushed (or why git was skipped), and any files you left out.

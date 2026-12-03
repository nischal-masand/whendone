# When done: workflow

The user wants their Mac to sleep or shut down once the current work is finished, and may want the work saved to git first. They are probably about to walk away. So: settle every choice now, then never stop to ask again. A question asked later will sit unanswered all night and the Mac will stay on.

The skill that sent you here gave you three things: the **action** (sleep or shutdown), the **arguments** the user typed, and the path of **power.sh**. Below, `POWER` means `bash <that path>`.

## 1. Settle the choices now, before any other work

Read the arguments:

- Git choice: `push` = commit and push. `commit` = commit only. `no-git`, `nogit` or `skip` = leave git alone.
- Countdown: a number such as `45`, `90s` or `2m`. Default 30 seconds.
- `test` or `dry-run`: do everything, but end with a test run that does not really sleep or shut down. Pass `--dry-run` to power.sh.
- Anything else is a task to finish first.

If no git choice was given, check the working folder with `git rev-parse --is-inside-work-tree`, and also any other repo you changed in this session.

- Not a repo, or a repo with no changes and nothing waiting to push: skip git. Don't ask.
- A repo with work in it: ask one question with AskUserQuestion. Header "Git", question "Save your work to git before the Mac <sleeps / shuts down>?", options "Commit & push (Recommended)", "Commit only", "Don't touch git". Keep the wording that short.

If the action is **shutdown**, run `POWER check` now while the user is still here. The first time, macOS may ask to let the app control "System Events". If it prints NOT_ALLOWED, tell the user in one line how to allow it, and that the Mac will sleep instead of shutting down until they do.

Then arm the backup, once every question is answered:

```
POWER backup <sleep|shutdown> --delay <seconds>
```

Add `--dry-run` for a test. If you later stop partway, waiting on a question, a permission prompt or anything else, and nothing is written for 30 minutes, the backup starts the countdown anyway. Step 4 replaces it. If it prints NOT_ARMED, carry on and mention it in the final summary.

Then tell the user in one short line what will happen, for example: "Got it. When I'm done I'll commit and push, then your Mac will sleep after a 30-second countdown you can cancel. If I get stuck for 30 minutes, it sleeps anyway."

## 2. Finish the work

If there is work in progress or a task in the arguments, finish it completely before going on. Do not ask any more questions: make the sensible choice and note it in the final summary. If you get stuck, stop trying, note what is unfinished, and still do steps 3 and 4. Leaving the Mac on doesn't help a user who has gone to bed.

If there is nothing left to do, go straight on.

## 3. Save to git (only if the user chose it)

Do this for each repo you worked in (by default, the repo of the working folder).

1. `git status --porcelain`. If there are no changes and nothing waiting to push, skip this repo.
2. `git add -A`. Then look at `git diff --cached --name-only` and unstage anything that looks secret with `git reset -q -- <file>`: `.env*`, `*.pem`, `*.key`, `*.p12`, `id_rsa*`, `credentials*`, `secrets*`, `service-account*.json`, and any file over 50 MB. Say in the summary which files you left out and why.
3. Commit on the current branch. Pass the message with `-m` flags (one for the subject, one per paragraph), not with `$(...)` or a heredoc: subject under 72 characters saying what changed, then a short body. Follow any commit attribution rules you have been given. Never use `--no-verify`. If a pre-commit hook fails, don't commit; note it.
4. Push, only if the user chose "Commit & push":
   - Detached HEAD: skip the push and note it.
   - The branch has an upstream: `git push`.
   - No upstream but an `origin` remote: `git push -u origin HEAD`.
   - No remote at all: skip the push and note it.
   - Never force-push. Never pull, merge or rebase. If the push is rejected, leave the commit on this Mac and note it.

Git problems never stop step 4. The files stay safe on disk whether or not the commit or push worked.

## 4. Sleep or shut down

Make this your last tool call:

```
POWER <sleep|shutdown> --delay <seconds>
```

Add `--dry-run` for a test. It returns at once and replaces the backup. A dialog then counts down with a Cancel button, and the Mac sleeps or shuts down when it runs out. If shut down is blocked (no permission, or an app with an unsaved document says no), the Mac sleeps instead. Everything is logged in `~/Library/Logs/when-done.log`.

## 5. Final message

Write this straight away so it is on screen before the countdown ends. Keep it short:

- What you finished, and anything left unfinished or stuck.
- Git: the commit (short hash, branch), whether it was pushed, and any files left out. Or "git skipped" with the reason.
- "Your Mac will <sleep / shut down> in <N> seconds. Click Cancel in the dialog to stop it, or tell me 'cancel'."

If the user later says cancel, run `POWER cancel`: it stops the countdown or the backup. `POWER status` shows which one is running.

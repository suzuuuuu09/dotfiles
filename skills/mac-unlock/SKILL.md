---
name: mac-unlock
description: Unlock this Mac's lock screen with a password typed into a T3 Code secret card, then relock it. Use when the user asks to unlock the Mac ("ロック開けて", "Macを開けて"), or when the lock screen blocks requested GUI work. Needs T3 Code's request_secret. Not for files, accounts, keychains, or other machines.
---

# Mac Unlock

Run `/usr/bin/swift scripts/mac-lock.swift <command>` from this skill's directory (about 10 seconds each).

1. **Consent**: a request to unlock is enough. If the lock merely blocks other work, ask first.
2. **`status`**: if `unlocked`, just do the work and leave the lock alone.
3. **`probe`**: continue only on `ready`, so the user never types a password that cannot be used.
4. **`request_secret`**: `delivery: "file"`, label `Mac のログインパスワード`. Reason: the task, entered once then deleted, Mac relocked afterwards. Stop if cancelled or timed out.
5. **`unlock <file>`**: pass the returned path unopened. Exit 0 means unlocked. The script deletes the file once it submits.
6. **Work**: only what was asked. For long work, run `caffeinate -d -t <seconds>` in the background.
7. **`lock`**: if you unlocked the Mac, as soon as the work ends or fails, unless the user wants it left unlocked. Stop your `caffeinate`.

Report whether the password file is deleted and the Mac is locked.

## Errors

- `nothing submitted`: the file remains. Resume from `probe` and reuse it. After 3 failures, delete it and report.
- `submitted once but still locked`: probably a wrong password, and repeats can lock the account. Ask the user; if they agree, resume from `probe` with a new card.
- `Accessibility permission is missing`: the user must allow this app in System Settings > Privacy & Security > Accessibility.
- `osascript` hangs: Finder and other apps block while locked. Check `status`.

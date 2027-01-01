# Mac Unlock Errors

- `nothing submitted`: the file remains. Resume from `probe` and reuse it. After 3 in a row, delete it and report.
- `submitted once but still locked`: probably a wrong password, and repeats can lock the account. Ask the user; if they agree, resume from `probe` with a new card.
- `Accessibility permission is missing`: the user must unlock the Mac by hand and allow the app running you (such as T3 Code) in System Settings > Privacy & Security > Accessibility. Then resume from `status`.
- `password file was not deleted`: delete the file at the printed path.
- `still unlocked`: run `lock` once more. If it fails again, tell the user the Mac is open and must be locked by hand.
- `osascript` hangs: Finder and other apps block while locked. If `status` says `locked`, the Mac relocked: resume from `probe` with a new card.

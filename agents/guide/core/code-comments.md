# Code Comment Rules

Write no comments by default. Wanting one outside these exceptions means **the code is at fault**: fix the code.

## Allowed

- Non-obvious behavior of externals you cannot change: library, OS, API, protocol.
- Doc comments for the contract of public functions, types, and modules used from outside.
- Links to the issue, pull request, RFC, or spec behind a constraint code cannot express. Without a link, use tests instead.
- License and legal headers.
- Suppressions of formatter and style-only rules (`prettier-ignore`), never of lint or type errors that catch bugs.

## Otherwise

- What the code does → naming, function extraction, restructuring.
- Constraints and warnings (`IMPORTANT`, `do not remove`) → types, runtime checks, tests, lint.
- Excuses for a workaround → fix the root cause.
- Section banners and old code → split the file or delete.

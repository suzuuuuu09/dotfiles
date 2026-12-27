# Code Comment Rules

Do not write comments by default. If you want to write one outside the exceptions below, **the code you are writing is at fault**. Fix the code instead of compensating with a comment.

## Allowed Comments

- **Non-obvious behavior of external factors you cannot change**: handling required by an external library, OS, API, or protocol specification.
- **Public API contracts**: doc comments on functions, types, and modules used from outside.
- **Grounds for constraints that code cannot express**: links to issues, pull requests, RFCs, or specifications.
- **License and legal headers**.
- **Suppressions for formatters and style-only rules**: `prettier-ignore` and similar. Never suppress lint or type errors related to bug detection or type safety.

## When You Want Any Other Comment

- **Explaining what the code does** → make it self-evident through naming, function extraction, or restructuring.
- **Constraints and warnings (`IMPORTANT`, `do not remove`, etc.)** → enforce them with types, runtime checks, tests, or lint.
- **Excusing a workaround** → fix the root cause.
- **Section banners and old code** → split the file or delete them.

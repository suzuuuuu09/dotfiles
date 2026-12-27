# Git Commit Rules

## Eligibility

Commit one logical unit, only when every check that exercises it passes and it adds no compiler or linter warnings. Confirm the target diff first and exclude pre-existing changes. Report unrelated existing failures instead of fixing them in the same commit.

## Message

`<emoji> <type>(<scope>): <subject>`, with a scope only when useful. Start the subject in lowercase except for proper nouns, acronyms, and case-sensitive identifiers. State why the change is needed, not what changed.

Use only these pairs; the hook rejects others:

- ✨ `feat`, 🐛 `fix`, 📝 `docs`, ⚡️ `perf`, ✅ `test`, ⏪️ `revert`, 📦 `deps`
- 💄 `style`: formatting only
- ♻️ `refactor`: neither a fix nor a feature
- 🔧 `chore`: configuration or development tooling

Omit the body when the subject makes the reason self-evident, except for breaking changes, security fixes, data migrations, and reverts. Include only non-obvious reasons, breaking changes, migration steps or cautions, and related issues or pull requests. Wrap at 72 characters, use `-` for lists, and put references last as a footer such as `Closes #12`.

## Boundaries

Prefer small, frequent commits that each work when applied and are safe to revert alone. Never commit work in progress. An implementation, its direct tests, and required usage docs may be one unit; split concerns that can be verified and reverted independently.

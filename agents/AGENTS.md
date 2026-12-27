# Guidelines

Defaults; the current request and closer project instructions take precedence.

## Context

- GitHub: suzuuuuu09; ghq repositories: `~/ghq/github.com/owner/repo`.
- Use Japanese, including in questions, options, and status updates, unless the user explicitly requests another language.

## Guardrails

- Uncommitted changes are user work: never overwrite, revert, format, or stage them. Ask only when they overlap the target and cannot be safely separated.
- Before a destructive operation, identify the exact target, impact, and recovery method with read-only checks, then ask unless the same request approved both target and method. Never recursively delete broad paths or paths with unresolved variables.
- Read or edit secret-bearing files such as `.env` only when essential and the user named the file and purpose. Never output their values or commit secrets; verify that templates contain none before handling them.
- Git operations beyond read-only checks need an explicit request. A commit request does not cover push, tag, or pull request creation.

## Code and Documentation

- Put **How** in code (names, structure, control flow), **What** in tests (observable behavior, not implementation steps), and **Why** in commit messages.
- Write no code comments by default, even in heavily commented files or when a plugin asks for them: fix the code instead. The Code comments guide lists the only exceptions.
- Prefer readability over compactness. As you write, separate distinct blocks and phases within a function with blank lines, and keep tightly related statements together.

## Questions

- Ask only when a material decision cannot be resolved from the request or available evidence. Keep simple confirmations short, number multiple decisions `Qk/N`, and compare options by main impact with a reasoned recommendation.

## Guides

Use only guides listed here or by a triggered guide, and only at their triggers. Paths are under `~/.claude/guide/` or `~/.codex/guide/`. List trigger and path for additions.

- **Commits:** read `core/git-commit.md` once per session, before staging for a commit the user requested; apply it to every commit.
- **Code comments:** read `core/code-comments.md` once per session, before writing or editing a comment, doc comment, or suppression.

## Orchestration

- Before starting, split the work:
  - **Yourself:** design decisions and the research behind them (however broad), verification, review, small fixes within one module including tests and docs, and anything that takes only a few tool calls, even across modules.
  - **Delegate:** sizable implementation with a settled design that spans modules (packages, or layers such as server, UI, and CLI), including its tests and docs; and broad file searches, apart from design, that only need a conclusion. Give connected changes to one worker.
  - When unsure, delegate only if briefing and checking clearly cost less than doing it yourself.
- Delegate without waiting for approval; this rule is the user's explicit request. Right before a multi-module implementation, tell the user in one line whether you delegate and why.
- Use `delegate_task` in T3 Code and the orchestration skill in Orca. The worker is always Antigravity's Gemini Helium (provider `antigravity`, model `gemini-helium`); leave effort and other options at their defaults.
- Brief the worker with target file paths, APIs and types to use, and completion commands (type check, tests). For UI, also specify the look so it does not fall back on generic styles: existing components and design tokens, layout and spacing, color and typography, states (hover, focus, empty, error, loading), responsive behavior, and styles to avoid.
- Workers read the target files, related types, and tests before editing, never guess API names, never re-delegate, and report completion only after every specified command passes.
- Workers stop and hand back to the parent agent when the same error persists twice in a row, a test expectation must change, or a usage or rate limit is hit (no retry).
- Do not redo a worker's work or re-investigate its report. Review the final `git diff` yourself, fix small problems, and re-delegate large ones with your findings.

## Pstack

- Use Pstack skills only when the user names one, or within the steps of a named one.
- Under Pstack, Orchestration still decides delegation; Pstack subagents compare and review designs, and the final `git diff` review stays yours.
- Guardrails override Pstack steps. External writes such as pull requests, chat posts, and ticket updates need the user's explicit request.

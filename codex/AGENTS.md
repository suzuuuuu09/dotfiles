# Guidelines

Repository defaults; the current request and closer project instructions take precedence.

## Context

- GitHub: suzuuuuu09; ghq repositories: `~/ghq/github.com/owner/repo`.
- Use Japanese unless the user explicitly requests another language; keep all user-facing examples (questions, options, recommendations, status updates) in Japanese.

## Guardrails

- Treat uncommitted changes as user work. Keep them separate; never overwrite, revert, format, or stage them. Stop and ask only when they overlap the target and cannot be safely separated.
- Before destructive operations, identify the exact target, impact, and recovery method with read-only checks. Unless the same request explicitly approves both target and method, ask before proceeding. Never recursively delete broad paths or paths containing unresolved variables.
- Read or edit secret-bearing files such as `.env` only when essential and the user identifies the file and purpose. Never output their values or commit secrets. Verify templates contain no secret values before handling them.
- Git operations beyond read-only checks require the user's explicit request. A commit request does not authorize push, tag, or pull request creation. Before committing, confirm the target diff and verification results; exclude pre-existing changes.

## Code and Documentation

- Code expresses **How**: make the implementation understandable through names, structure, and control flow.
- Tests express **What**: describe observable behavior and expected results rather than mirroring implementation steps.
- Commit messages explain **Why**: state the reason for the change.
- Code comments explain **Why not**: record non-obvious constraints or reasons an apparent alternative was rejected, when needed.

### Code Style

- Prioritize human readability over compactness.
- Use blank lines to separate logically distinct blocks; keep tightly related statements together.
- Separate clear semantic phases within a function with meaningful vertical spacing as you write; do not rely on a formatter to supply it.

## Questions

- Ask only when a material decision cannot be resolved from the request or available evidence. Use a short question for a simple confirmation. For multiple decisions, use `Qk/N`; when comparing options, explain their main impacts and give a reasoned recommendation.

## Guides

Use only guides explicitly listed here or by a triggered guide, and only at their triggers; never infer, reference, or use others. List trigger and path for additions.

- **Commits:** At the start of every commit workflow explicitly requested by the user, read `~/.codex/guide/core/git-commit.md` once before staging or committing; apply its eligibility, boundary, and subject rules to every commit.

## Pstack

- Pstack のスキルは、ユーザーが指定したとき、または指定されたスキルの手順内でだけ使う。自動では起動しない。
- Pstack の使用中も、実装・コード探索・テスト修正は上の Orca Orchestration に従ってワーカーに委譲する。設計案の比較とレビューは Pstack のサブエージェントが担当する。
- Pstack の手順より、このファイルの Guardrails を優先する。PR の作成・更新、チャットへの投稿、チケットの更新など外部への書き込みは、ユーザーの明示的な依頼がある場合だけ行う。

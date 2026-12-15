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

- **Commits:** At the start of every commit workflow explicitly requested by the user, read `guide/core/git-commit.md` next to this file (`~/.claude/guide/` or `~/.codex/guide/`) once before staging or committing; apply its eligibility, boundary, and subject rules to every commit.

## Orca Orchestration

<!-- 運用メモ: ~/.config/opencode/opencode.jsonc の agent.build で muse-ember-1.1-free + variant max 固定中。12/16 17:00 JST の無料終了後に variant とモデルを見直す -->

- ワーカーへの委譲は、互いに独立した大きめの作業（複数モジュールにまたがる実装、広いファイル調査）で、ブリーフ作成と結果確認を足しても自分でやるより安く済むときに限る。委譲には Orca の orchestration スキルを使う。
- 数回のファイル読み取りや編集で終わる作業、検証やレビューは委譲せず自分で行う。
- 委譲したら任せきる。ワーカーの作業をやり直したり、報告を自分で再調査したりしない。
- ワーカーには常に `--agent opencode2` を指定し、`--model` と `--effort` フラグは付けない（`opencode2` 側の既定設定を使う）。
- 親エージェントは委譲前に、対象ファイルパス・使用するAPIや型・完了条件（実行する型チェック/テストコマンド）を明示する。
- UI デザインを伴う作業を委譲するときは、ワーカーが既定のありがちなスタイルで埋めないよう、見た目を詳細に指定する。使う既存コンポーネントとデザイントークン、レイアウトと余白、色とタイポグラフィ、状態（hover・focus・空・エラー・読み込み中）、レスポンシブの挙動、避けるスタイルを具体名で伝える。
- ワーカーは編集前に対象ファイルと関連する型定義・テストを読み、推測でAPI名を書かない。指定コマンドがすべて通るまで完了報告しない。
- 以下の場合は作業を止めて親エージェントが引き取る：
  - 同じエラーが2回連続で解消しないとき
  - テストの期待値変更が必要なとき
  - 無料枠上限・レート制限エラーが出たとき（リトライしない）
- 設計判断とワーカー完了後の最終 `git diff` レビューは親エージェントが行う。

## Pstack

- Pstack のスキルは、ユーザーが指定したとき、または指定されたスキルの手順内でだけ使う。自動では起動しない。
- Pstack の使用中も、委譲するかどうかとその手順は上の Orca Orchestration に従う。設計案の比較とレビューは Pstack のサブエージェントが担当する。
- Pstack の手順より、このファイルの Guardrails を優先する。PR の作成・更新、チャットへの投稿、チケットの更新など外部への書き込みは、ユーザーの明示的な依頼がある場合だけ行う。

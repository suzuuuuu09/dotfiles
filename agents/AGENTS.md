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
- Code comments are not written by default: fix the code instead. The Code comments guide lists the only exceptions.

### Code Style

- Prioritize human readability over compactness.
- Use blank lines to separate logically distinct blocks; keep tightly related statements together.
- Separate clear semantic phases within a function with meaningful vertical spacing as you write; do not rely on a formatter to supply it.

## Questions

- Ask only when a material decision cannot be resolved from the request or available evidence. Use a short question for a simple confirmation. For multiple decisions, use `Qk/N`; when comparing options, explain their main impacts and give a reasoned recommendation.

## Guides

Use only guides explicitly listed here or by a triggered guide, and only at their triggers; never infer, reference, or use others. List trigger and path for additions.

- **Commits:** At the start of every commit workflow explicitly requested by the user, read `guide/core/git-commit.md` next to this file (`~/.claude/guide/` or `~/.codex/guide/`) once before staging or committing; apply its eligibility, boundary, and subject rules to every commit.
- **Code comments:** Before writing or editing any code comment, including doc comments and suppressions, read `guide/core/code-comments.md` in the same location once per session; apply it to every comment you write.

## Orchestration

- 着手前に作業を見渡し、親とワーカーの分担を決める。
  - **自分で行う：** 設計判断とそのための調査（範囲が広くても）、検証、レビュー、1つのモジュール内の小さな修正（そのテストと文書を含む）、モジュールをまたぐ文言などの数か所の機械的な置き換え。
  - **委譲する：** 設計が決まっていて、複数のモジュール（パッケージや、サーバー・画面・CLI などの層）にまたがる、まとまった大きさの実装。テストと文書の更新も含めて渡す。設計とは別に、結論だけが必要な広いファイル調査も委譲する。
  - 迷ったら、ワーカーへの説明と結果の確認にかかる手間が、自分で実装する手間を明らかに下回るときだけ委譲する。数回のツール呼び出しで終わる変更は、複数のモジュールにまたがっていても自分で行う。つながった変更は分割せず、まとめて1人のワーカーに渡す。
- 委譲は、ユーザーの指示や確認を待たずに自動で行う。この規定を、委譲についてのユーザーの明示的な依頼とみなす。ワーカー自身は再委譲しない。
- 複数のモジュールにまたがる実装を始める直前に、委譲するかどうかとその理由をユーザーに一言伝える。
- 委譲には、T3 Code 上では `delegate_task`、Orca 上では orchestration スキルを使う。
- 委譲したら任せきる。ワーカーの作業をやり直したり、報告を自分で再調査したりしない。レビューで見つけた小さな問題は親が直し、大きな直しは指摘を添えて委譲し直す。
- ワーカーには常に Antigravity の Gemini Helium を使う（`delegate_task` ではプロバイダー `antigravity`、モデル `gemini-helium`）。effort などのオプションは指定せず、既定設定を使う。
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
- Pstack の使用中も、委譲するかどうかとその手順は上の Orchestration に従う。設計案の比較とレビューは Pstack のサブエージェントが担当する。
- Pstack の手順より、このファイルの Guardrails を優先する。PR の作成・更新、チャットへの投稿、チケットの更新など外部への書き込みは、ユーザーの明示的な依頼がある場合だけ行う。

# 外部Skillソースの管理

[agent-skills-nixの公式Source Registry](https://github.com/Kyure-A/agent-skills-nix/blob/master/docs/source-registry.md)
を使います。`sources/*.nix` に取得元と探索条件、`sources.lock.json` に
リビジョンとハッシュを保存します。選択するSkillと変換は従来どおり
`.config/nix/home/common/agent-skills.nix` で管理します。
自作Skillの置き場所やインストール先は変わりません。

すべてのコマンドはリポジトリルートで実行します。全件更新は次のとおりです。

```sh
nix run .#skills-sources-lock
nix shell --inputs-from . nixpkgs#npins -c npins -d agents/omp/plugins/npins update
```

マニフェストの `pin.branch` は更新時に追従するブランチです。
`pin.at` を持つソースはそのコミットに固定し、更新時にも追従しません。
固定コミットを変更する場合は `pin.at` を編集してロックを再生成します。
ビルドやHome Manager適用時にはロック済みソースだけを取得します。

公式アプリは全件更新用です。Skillソースを1件だけ更新するときは、対象の
マニフェストだけを渡し、生成したロックを既存のロックへ統合します。
この方法なら `pin.at` による固定も維持されます。次は `ponytail` の例です。

```sh
work_dir=$(mktemp -d) && (
  set -eu
  mkdir "$work_dir/sources"
  cp agents/skill-sources/sources/ponytail.nix "$work_dir/sources/"
  nix run .#skills-sources-lock -- \
    --manifest-dir "$work_dir/sources" --lock-file "$work_dir/updated.json"
  jq --slurpfile update "$work_dir/updated.json" \
    '.manifests += $update[0].manifests | .npins.pins += $update[0].npins.pins' \
    agents/skill-sources/sources.lock.json > "$work_dir/merged.tmp"
  mv "$work_dir/merged.tmp" "$work_dir/merged.json"
)
diff -u agents/skill-sources/sources.lock.json "$work_dir/merged.json"
```

途中で失敗すると候補の `merged.json` は生成されず、元のロックは変わりません。
`diff` は差分がある場合に終了コード1を返します。
生成が成功し、表示された差分を確認した後に、次のコマンドを別途実行します。

```sh
cp "$work_dir/merged.json" agents/skill-sources/sources.lock.json
```

OMP Pluginの個別更新はnpinsの公式CLIを使います。

```sh
nix shell --inputs-from . nixpkgs#npins -c \
  npins -d agents/omp/plugins/npins update omp-jev-auto-mode
```

自動更新は既存の日次・手動のRenovateで行います。2種類のlockをカスタム
マネージャーで読み、SHA固定のSkillと凍結したnpinsエントリーを除外して、
更新を1つのPRにまとめます。`scripts/renovate-agent-sources.sh` は更新後のSHAを
変えず、公式npinsでURLとハッシュだけを再生成します。

対象コミットのCIが成功すると、次回のRenovate実行で自動マージします。
ロックのJSONだけが変わるPRでもmacOS／LinuxのNix CIが起動します。
後処理の検証は次のコマンドで実行できます。

```sh
nix shell --inputs-from . nixpkgs#python3 nixpkgs#jq -c \
  python3 scripts/test_renovate_agent_sources.py
```

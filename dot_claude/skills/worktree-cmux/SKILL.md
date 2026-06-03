---
name: worktree-cmux
description: Use when the user wants several coding tasks worked in parallel, each in its own isolated git worktree and its own terminal/Claude session — e.g. 「gtrでworktreeを作ってcmuxの別ターミナルで並行して進めて」「別ターミナルで並列に作業」「worktreeで並行作業」, or when cleaning up such parallel gtr worktree / cmux workspace sessions afterward. Requires the `gtr` (git worktree runner) and `cmux` CLIs.
---

# worktree-cmux: 並列worktreeをcmuxターミナルで走らせる

## Overview

各タスクを独立した git worktree に隔離し、`cmux` の別ワークスペース（別ターミナル）で
それぞれ Claude セッションを自動起動して並行作業させる。最後にまとめて片付ける。

**核心:** タスク指示はインラインで `--command` に埋めず、必ず `/tmp/gtr-task-<branch>.md`
へ書き出して `claude "$(cat ...)"` で渡す。これでクォート崩れを回避し、各セッションに
superpowers ワークフロー遵守の定型ヘッダを確実に注入できる。

## When to Use

- ユーザーが複数タスクを「別ターミナルで並行して進めたい」と明示したとき
- worktree で作業を隔離しつつ、各々に独立した Claude を立ち上げたいとき
- 上記で作った worktree / cmux ワークスペースを片付けるとき

**Not for:** 単一タスク（worktree 不要）、Claude を起動せず worktree だけ欲しいとき
（`gtr new` だけで足りる）。

## 事前確認

```bash
command -v gtr cmux || echo "gtr/cmux が必要"   # 無ければ中断して案内
cmux ping                                        # cmux デーモン到達確認
```

タスク群を確定する（各タスク = ブランチ名 + タスク指示文）。ユーザー指示から抽出し、
不明なら確認する。

## 各タスクごとの起動手順（タスク数だけ繰り返す）

```bash
BRANCH=feature-login                                  # タスクのブランチ名
gtr new "$BRANCH" --yes                               # worktree 作成（非対話）
WORKTREE="$(gtr go "$BRANCH")"                        # 絶対パス解決（ハードコード禁止）

# セットアップコマンドを worktree 直下のロックファイルから自動検出（下表）
SETUP='npm ci'                                        # 検出結果を入れる

# タスク指示を一時ファイルへ（インライン埋め込みは絶対にしない）
cat > "/tmp/gtr-task-$BRANCH.md" <<'EOF'
このリポジトリの superpowers ワークフロー（brainstorm → spec/plan → TDD 実装）に沿って進め、
CLAUDE.md の方針を厳守してください。

# タスク
<ここにユーザーのタスク指示を具体的に記述>
EOF

# cmux 別ワークスペースを開き、可視ターミナル内で「セットアップ && Claude起動」
cmux new-workspace \
  --cwd "$WORKTREE" \
  --name "$BRANCH" \
  --focus false \
  --command "$SETUP"' && claude "$(cat /tmp/gtr-task-'"$BRANCH"'.md)"'
```

注意: `--command` 文字列は最終的に
`npm ci && claude "$(cat /tmp/gtr-task-feature-login.md)"` の形になればよい。手で組むなら
このリテラルをそのまま渡すのが確実。

## セットアップ自動検出

worktree には `node_modules` 等が無いので、ロックファイルから再現インストールを選ぶ。

| worktree 直下にあるファイル | セットアップコマンド |
|---|---|
| `package-lock.json` | `npm ci` |
| `pnpm-lock.yaml` | `pnpm install --frozen-lockfile` |
| `yarn.lock` | `yarn install --frozen-lockfile` |
| `bun.lockb` | `bun install --frozen-lockfile` |
| いずれも無い | セットアップ省略（`--command 'claude "$(cat ...)"'`） |

## 報告

全ワークスペース起動後、対応表と覗き方を提示する。

```bash
cmux list-workspaces                       # workspace ref ↔ ブランチ の対応
# 覗く: cmux で該当 workspace に切替 / git gtr go <branch> でパス取得
# 直接実行: git gtr run <branch> npm test
```

## 片付け（作業完了後に依頼されたら）

```bash
# 1. マージ状況を確認（未マージを消さない）
gh pr view <n> --json state -q .state       # PR がある場合
git -C "$(gtr go 1)" branch --merged main

# 2. ワークスペース内のハングしたプロセス（claude/dual-review 等）を止めて閉じる
cmux list-pane-surfaces --workspace workspace:N         # 状態確認
cmux respawn-pane --workspace workspace:N --command "exec zsh -l"   # プロセス停止
cmux close-surface --surface surface:M --workspace workspace:N      # クローズ

# 3. worktree とブランチを撤去
gtr clean --merged --dry-run                # まず確認
gtr clean --merged --yes                    # マージ済みworktree+ローカルブランチ削除
# 個別なら: gtr rm <branch> --delete-branch

# 4. 一時ファイル削除
rm -f /tmp/gtr-task-*.md
```

## Common Mistakes

| やりがちな失敗 | 正しいやり方 |
|---|---|
| タスク指示を `--command` にインライン埋め込み | `/tmp/gtr-task-<branch>.md` に書き出し `claude "$(cat ...)"` |
| worktree パスをハードコード | `gtr go <branch>` で解決 |
| `npm ci` を別 `gtr run` で先に流す | `--command 'npm ci && claude ...'` で可視ターミナル内に統合 |
| `--focus true` で起動して画面が奪われる | `--focus false`（各ワークスペースは後で切替） |
| close-workspace を名前で閉じようとする | `list-workspaces`/`list-pane-surfaces` の ref を使う |
| 未マージ worktree を削除 | `gtr clean --merged` でマージ済みのみ対象 |
| タスク指示にワークフロー方針を書かない | 定型ヘッダ（superpowers + CLAUDE.md 遵守）を必ず付ける |

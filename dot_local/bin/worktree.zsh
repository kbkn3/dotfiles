# herdr worktree create + 主 worktree からの .env 自動コピー。
# herdr の JSON スキーマに依存すると壊れやすいので、作成前後の
# `git worktree list` 差分で新規 worktree を検出する。
# 引数は herdr worktree create にそのまま渡す（--branch 等）。
hwt() {
  git rev-parse --show-toplevel >/dev/null 2>&1 || {
    echo "git リポジトリ内で実行してください" >&2
    return 1
  }
  local before after
  before=$(git worktree list --porcelain | awk '/^worktree /{print $2}' | sort)
  herdr worktree create "$@" || return
  after=$(git worktree list --porcelain | awk '/^worktree /{print $2}' | sort)
  comm -13 <(echo "$before") <(echo "$after") | while read -r p; do
    [ -n "$p" ] && (cd "$p" && worktree-sync-env)
  done
}

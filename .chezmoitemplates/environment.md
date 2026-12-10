## この環境の事実

- zsh は `~/.zshenv` で `ZDOTDIR=~/.config/zsh` を設定する XDG 構成。`~/.zshrc` は一切読まれない。PATH やシェル設定の追記先は `~/.config/zsh/.zshrc`（非対話シェルでも必要なら `~/.zshenv` 側）。rcfile を自動編集するツールは `~/.zshrc` を書き換えて空振りするので manual 設定にする
- dotfiles は chezmoi 管理。実ソースは `~/.local/share/chezmoi` の単一クローン（`chezmoi source-path` で確認可）。別クローンを作らない
- git worktree を作成するときは `hwt <args>` を使う（`herdr worktree create` を包み、主 worktree から物理 `.env` を自動コピーする zsh 関数。定義は `~/.local/bin/worktree.zsh`）。非対話シェルでは未定義なので `source ~/.local/bin/worktree.zsh` してから使う。素の `git worktree add` で作った場合は作成後に worktree 内で `worktree-sync-env` を実行して env をコピーする（direnv/mise は物理 `.env` を作らないので代替にならない）

## 作業スタイル

- 分析・調査で数値が近似一致しただけの結論を「確定」「完全」「残課題なし」と断定しない。範囲・感度・示唆の表現にとどめ、大きな結論は提示前に Codex で批判的検証にかける
- 「別セッションでやるのでプロンプトを出力して」と頼まれたら、現セッションでリポジトリ調査を先回りしない。調査は「新セッションの最初のステップ」としてプロンプトに組み込む
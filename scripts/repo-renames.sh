#!/usr/bin/env bash
#
# GitHub で改名した repo に、この Mac の clone を追従させる（install.sh から呼ぶ）
#
# 背景: GitHub は旧 URL を転送するが、ghq の clone 先のフォルダ名は変わらない。放っておくと、install.sh が
#   新しい名前で別に clone し、旧フォルダの未 push の変更が置き去りになる。
#
# 使い方（どちらも、何度実行してもよい）:
#   scripts/repo-renames.sh move     # install.sh の最初: フォルダを改名し、旧名を symlink として残す
#   scripts/repo-renames.sh cleanup  # install.sh の最後: 旧名の symlink を消す
# 2 回に分けるのは、~/.claude などのリンクが旧名を指したままの間も、設定が外れないようにするため。
#
# Claude の起動中は改名しない。~/.claude のリンクを張り替えると、動作中の Claude の sandbox がリンクを隔離し、
# 設定が無言で外れる（eumesy/ai の docs/security.md）。
# 対象外: この dotfiles 自体の改名（実行中の install.sh の場所が変わる）と、大文字・小文字だけの改名。
#
# 依存: git・pgrep（macOS 標準）
set -euo pipefail
cd "$(dirname "$0")/.."

# ---- CONFIG（環境変数はテスト用）----
RENAMES_FILE="${REPO_RENAMES_FILE:-REPO_RENAMES.tsv}"
BLOCKERS="${REPO_RENAMES_BLOCKERS:-claude|Claude}"  # CLI とデスクトップ版のプロセス名
ROOT="$HOME/ghq/github.com"
LINK_DIRS=("$HOME/.claude" "$HOME/.local/bin")  # install.sh が repo へのリンク（絶対パス）を置く場所
# -------------------------------------

old_links() { # $1: 旧フォルダ。そこを指すリンクを 1 行ずつ出す
  local dir
  for dir in "${LINK_DIRS[@]}"; do
    [ -d "$dir" ] || continue
    # sandbox が隔離した残骸（.CLAUDE.md.claude-sandbox-quarantine-*）は、使われていないので数えない
    find "$dir" -maxdepth 1 -type l -lname "$1/*" ! -name '*-sandbox-quarantine-*'
  done
}

stop_if_claude_is_running() { # $1: 旧名  $2: 新名
  local status=0
  # -a: 自分を起動した Claude も数える（macOS の pgrep は既定で祖先を除く）
  pgrep -aqx "$BLOCKERS" || status=$?
  [ "$status" -ne 1 ] || return 0  # 1 = 該当なし。それ以外の失敗（調べられない）も、起動中とみなして止まる
  {
    echo "==> $1 was renamed to $2 on GitHub, and this Mac must follow. That is not safe while Claude is running."
    echo "    Quit Claude completely (every CLI session, the desktop app, VS Code), then run this from a plain terminal:"
    echo "      ~/dotfiles/install.sh"
    echo "    Still running (a bare version number is the Claude Code CLI):"
    pgrep -alx "$BLOCKERS" || true
  } >&2
  exit 1
}

move() { # $1: 旧名  $2: 新名
  local old_dir="$ROOT/$1" new_dir="$ROOT/$2" url links
  if [ -L "$old_dir" ]; then  # 改名済み。旧名のリンクが残っていれば、この後の install.sh が張り替える
    links="$(old_links "$old_dir")"
    [ -z "$links" ] || stop_if_claude_is_running "$1" "$2"
    return 0
  fi
  # 旧名が無い、または両方ある（cleanup が知らせる）なら、何もしない
  [ -e "$old_dir/.git" ] && [ ! -e "$new_dir" ] || return 0
  # 旧名が別の repo に再利用されていたら触らない
  url="$(git -C "$old_dir" remote get-url origin 2>/dev/null || true)"
  case "${url%.git}" in
    *[:/]"$1" | *[:/]"$2") ;;
    *) echo "==> Not renaming $old_dir: its origin is ${url:-not set}, not $1"; return 0 ;;
  esac
  stop_if_claude_is_running "$1" "$2"
  echo "==> Renaming $old_dir -> $new_dir"
  # 途中で失敗しても再実行で終えられるよう、remote を先に直し、worktree は cleanup で直す
  git -C "$old_dir" remote set-url origin "${url/$1/$2}"  # ssh / https の別は保つ
  mkdir -p "$(dirname "$new_dir")"
  mv "$old_dir" "$new_dir"
  ln -s "$new_dir" "$old_dir"
}

cleanup() { # $1: 旧名  $2: 新名
  local old_dir="$ROOT/$1" new_dir="$ROOT/$2" links
  if [ ! -L "$old_dir" ]; then
    if [ -e "$old_dir" ] && [ -e "$new_dir" ] && [ ! "$old_dir" -ef "$new_dir" ]; then
      echo "==> Both $old_dir and $new_dir exist. Check the old one for work you have not pushed, then delete it:"
      echo "      git -C $old_dir status -sb; git -C $old_dir stash list; git -C $old_dir log --branches --not --remotes --oneline"
    fi
    return 0
  fi
  [ "$old_dir" -ef "$new_dir" ] || return 0  # 別の場所を指す symlink は、このスクリプトが作ったものではない
  links="$(old_links "$old_dir")"
  if [ -n "$links" ]; then
    echo "==> Kept $old_dir because these links still use the old name:"
    printf '%s\n' "$links" | sed 's/^/      /'
    return 0
  fi
  git -C "$new_dir" worktree repair  # 旧名で互いを指している worktree を、旧名が使えるうちに直す
  rm "$old_dir"
  echo "==> Removed the old name $old_dir (now $new_dir). If an app still opens the old folder, open the new one there"
}

case "${1:-}" in move | cleanup) ;; *) echo "usage: $0 move|cleanup" >&2; exit 2 ;; esac
while IFS=$'\t' read -r old new || [ -n "$old" ]; do
  case "$old" in '' | '#'*) continue ;; esac
  [ -n "$new" ] || { echo "error: $RENAMES_FILE: no new name for $old" >&2; exit 1; }
  "$1" "$old" "$new"
done < "$RENAMES_FILE"

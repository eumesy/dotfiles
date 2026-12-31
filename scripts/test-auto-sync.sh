#!/usr/bin/env bash
#
# scripts/dotfiles-auto-sync.sh のテスト。一時フォルダを HOME にし、手元の bare repo を origin にして動かすので、
# 実際の clone・GitHub・launchd には触れない。
#
# 使い方: scripts/test-auto-sync.sh
set -euo pipefail
cd "$(dirname "$0")/.."
script="$PWD/scripts/dotfiles-auto-sync.sh"
# mktemp の失敗に気づかないまま進むと、EXIT の rm が別のフォルダを消しうるので、分けて確かめる
base="$(mktemp -d "${TMPDIR:-/tmp}/test-auto-sync.XXXXXX")" || exit 1
trap 'rm -rf "$base"' EXIT
base="$(cd "$base" && pwd -P)" || exit 1
fail=0
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE  # git の hook から呼ばれても、テスト用の repo だけを操作する
export HOME="$base/home" GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
unset XDG_CONFIG_HOME
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t
root="$HOME/ghq/github.com/eumesy"
mkdir -p "$root"

ok() { # ok <説明> <コマンド...>
  local name=$1; shift
  if "$@"; then echo "ok: $name"; else echo "NG: $name"; fail=1; fi
}
not() { ! "$@"; }
push_update() { # push_update <repo>: 別の Mac からの push
  echo new > "$base/$1.other/update"
  git -C "$base/$1.other" add update
  git -C "$base/$1.other" commit -qm update
  git -C "$base/$1.other" push -q
}
setup() { # setup <repo> <既定ブランチ>: clone 済みで、origin が 1 commit 進んでいる状態を作る
  git init -q --bare -b "$2" "$base/$1.git"
  git clone -q "$base/$1.git" "$base/$1.other" 2>/dev/null
  git -C "$base/$1.other" commit -q --allow-empty -m init
  git -C "$base/$1.other" push -q origin "$2"
  git clone -q "$base/$1.git" "$root/$1"
  push_update "$1"
}
run() { AUTO_SYNC_LOCK_DIR="$base/lock" "$script" >> "$base/out" 2>&1; }

setup dotfiles main
echo draft > "$root/dotfiles/draft"
git -C "$root/dotfiles" add draft
setup ai main
git -C "$root/ai" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/master  # 既定ブランチを変える前に clone した Mac
setup research-env main
git -C "$root/research-env" remote set-head origin -d
setup publications main
setup public_html master
run
ok "updates dotfiles, keeping uncommitted changes" test -f "$root/dotfiles/update" -a -f "$root/dotfiles/draft"
ok "updates a repo whose recorded default branch is stale" test -f "$root/ai/update"
ok "updates a repo without a recorded default branch" test -f "$root/research-env/update"
ok "updates publications" test -f "$root/publications/update"
ok "updates public_html, whose default branch is master" test -f "$root/public_html/update"

rm -rf "$root" "$base"/*.git "$base"/*.other
mkdir -p "$root"
setup publications main
setup public_html master
echo draft > "$root/publications/draft"
git -C "$root/public_html" switch -qc topic
git -C "$root/public_html" branch -q --set-upstream-to=origin/master
run
ok "leaves a repo with uncommitted changes alone" not test -e "$root/publications/update"
ok "leaves a repo on a work branch alone" not test -e "$root/public_html/update"

git -C "$root/public_html" switch -q master
git -C "$root/public_html" commit -q --allow-empty -m local
before="$(git -C "$root/public_html" rev-parse HEAD)"
run
ok "does not rebase unpushed commits" test "$(git -C "$root/public_html" rev-parse HEAD)" = "$before"

[ "$fail" -eq 0 ] || cat "$base/out" >&2
exit "$fail"

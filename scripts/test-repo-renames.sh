#!/usr/bin/env bash
#
# scripts/repo-renames.sh のテスト。一時フォルダを HOME にして動かすので、実際の clone や ~/.claude には触れない。
#
# 使い方: scripts/test-repo-renames.sh（AI の sandbox の中では pgrep が使えず失敗するので、外で実行する）
set -euo pipefail
cd "$(dirname "$0")/.."
script="$PWD/scripts/repo-renames.sh"
# mktemp の失敗に気づかないまま進むと、EXIT の rm が別のフォルダを消しうるので、分けて確かめる
base="$(mktemp -d)" || exit 1
trap 'rm -rf "$base"' EXIT
base="$(cd "$base" && pwd -P)" || exit 1
fail=0
NOT_RUNNING=no-such-process-name
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE  # git の hook から呼ばれても、テスト用の repo だけを操作する

ok() { # ok <説明> <コマンド...>
  local name=$1; shift
  if "$@"; then echo "ok: $name"; else echo "NG: $name"; fail=1; fi
}
not() { ! "$@"; }
said() { grep -q -- "$1" "$home/out"; }
run() { # 失敗しても止めない（結果は各項目で確かめる）
  HOME="$home" PATH="$home/bin:$PATH" REPO_RENAMES_FILE="$home/RENAMES.tsv" REPO_RENAMES_BLOCKERS="$blockers" \
    "$script" "$@" > "$home/out" 2>&1 && status=0 || status=$?
}
setup() { # setup <名前>: 旧名の clone が 1 つある Mac を作る
  home="$base/$1"; root="$home/ghq/github.com"; blockers=$NOT_RUNNING
  mkdir -p "$root" "$home/.claude" "$home/.local/bin" "$home/bin"
  printf '# comment\nme/old\tme/new\n' > "$home/RENAMES.tsv"
  git init -q -b main "$root/me/old"
  git -C "$root/me/old" -c user.name=t -c user.email=t commit -q --allow-empty -m init
  git -C "$root/me/old" remote add origin git@github.com:me/old.git
  echo draft > "$root/me/old/uncommitted"
}
linked() { git -C "$1" status --short > /dev/null 2>&1; }

setup move
git -C "$root/me/old" worktree add -q "$home/outside" -b outside
git -C "$root/me/old" worktree add -q "$root/me/old/.worktrees/inside" -b inside
ln -s "$root/me/old/uncommitted" "$home/.claude/settings"
ln -s "$root/me/old/uncommitted" "$home/.local/bin/tool"
run move
ok "renames the folder and keeps uncommitted files" test -f "$root/me/new/uncommitted"
ok "keeps old links working until they are replaced" test -f "$home/.claude/settings"
ok "updates the remote, keeping ssh" test "$(git -C "$root/me/new" remote get-url origin)" = git@github.com:me/new.git
run cleanup
ok "keeps the old name while a link still uses it" test -L "$root/me/old"
ok "lists each link that uses it on its own line" grep -qx " *$home/.claude/settings" "$home/out"
blockers=bash
run move
ok "stops before links are replaced while Claude is running" test "$status" -ne 0
blockers=$NOT_RUNNING
ln -sfn "$root/me/new/uncommitted" "$home/.claude/settings"
ln -sfn "$root/me/new/uncommitted" "$home/.local/bin/tool"
run cleanup
ok "removes the old name" not test -L "$root/me/old"
git -C "$root/me/new" worktree prune
ok "worktrees outside the repo still work" linked "$home/outside"
ok "worktrees inside the repo still work" linked "$root/me/new/.worktrees/inside"
run move; run cleanup
ok "does nothing the second time" test ! -s "$home/out"

setup manual
mv "$root/me/old" "$root/me/new"; ln -s new "$root/me/old"
blockers=bash
run move
ok "does not stop when only the old name is left" test "$status" -eq 0
run cleanup
ok "removes a relative symlink made by hand" not test -L "$root/me/old"

setup blocked
blockers=bash
run move
ok "stops while Claude is running" test "$status" -ne 0
ok "leaves the folder alone when it stops" not test -e "$root/me/new"
ok "tells what to do" said Quit

setup unknown
printf '#!/bin/sh\nexit 3\n' > "$home/bin/pgrep"; chmod +x "$home/bin/pgrep"
run move
ok "stops when it cannot tell whether Claude is running" not test -e "$root/me/new"

setup reused
git -C "$root/me/old" remote set-url origin https://github.com/me/old-tools.git
run move
ok "leaves a folder of another repo alone" not test -e "$root/me/new"
ok "says why" said old-tools

setup both
git init -q "$root/me/new"
run move; run cleanup
ok "never deletes or merges when both exist" test -f "$root/me/old/uncommitted"
ok "reports that both exist" said "$root/me/old"

setup fresh
rm -rf "$root"
run move; run cleanup
ok "does nothing on a new Mac" test ! -s "$home/out"

exit "$fail"

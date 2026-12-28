#!/usr/bin/env bash
#
# この Mac の名前（ComputerName・LocalHostName・HostName）を、まとめて同じ値に設定する。
#
# 使い方:
#   scripts/set-hostname.sh           # 今の名前を表示し、新しい名前を聞く（空のまま Enter でやめる）
#   scripts/set-hostname.sh studio    # 聞かずに設定する
#   scripts/set-hostname.sh --check   # 設定済みなら 0（setup-steps.sh が使う）
# 何度でも実行し直せる。sudo を使うので、管理者のパスワードを聞かれる。
#
# 依存: bash 3.2 以降・scutil・sudo（いずれも macOS 標準）
set -euo pipefail
export LC_ALL=C  # 名前の検査で、[A-Za-z] が é などに一致しないようにする

# ComputerName: Finder や AirDrop での表示名、LocalHostName: <名前>.local、HostName: hostname コマンドやプロンプト。
# この順に設定し、最初と最後が同じなら 3 つとも設定済みとみなす（is_configured）
NAME_KEYS=(ComputerName LocalHostName HostName)
# 3 つに同じ値を入れるので、最も制約の強い LocalHostName（DNS の 1 ラベル）に合わせる
NAME_PATTERN='^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$'
NAME_RULE="Use 1-63 letters, digits, or hyphens (no hyphen at either end)."

is_valid() { [[ "$1" =~ $NAME_PATTERN ]]; }

# macOS の初期状態では HostName が空なので、未設定と分かる。改名が途中で失敗したときも、最初と最後が食い違う。
# LocalHostName は見ない（同じ名前の端末がネットワークにあると、macOS が末尾に -2 などを付けるため）
is_configured() {
  local computer host
  computer="$(scutil --get ComputerName 2>/dev/null)" || return 1
  host="$(scutil --get HostName 2>/dev/null)" || return 1
  [ -n "$host" ] && [ "$computer" = "$host" ]
}

show_names() {
  local key value
  for key in "${NAME_KEYS[@]}"; do
    value="$(scutil --get "$key" 2>/dev/null)" || value="(not set)"
    printf '    %-14s %s\n' "$key" "$value"
  done
}

if [ "$#" -gt 1 ]; then
  echo "usage: scripts/set-hostname.sh [--check | <name>]" >&2
  exit 2
fi

name="${1:-}"
if [ "$name" = --check ]; then
  if is_configured; then exit 0; else exit 1; fi
fi

if [ -z "$name" ]; then
  echo "Current names:"
  show_names
  echo "$NAME_RULE"
  while :; do
    printf 'New name for this Mac (e.g. studio; empty to cancel): '
    IFS= read -r name || name=""
    if [ -z "$name" ]; then
      echo "Canceled. Nothing was changed."
      exit 1
    fi
    if is_valid "$name"; then break; fi
    echo "Invalid name. $NAME_RULE"
  done
elif ! is_valid "$name"; then
  echo "Invalid name: $name. $NAME_RULE" >&2
  exit 2
fi

for key in "${NAME_KEYS[@]}"; do
  sudo scutil --set "$key" "$name"
done
echo "Updated names:"
show_names

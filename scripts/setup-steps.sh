#!/usr/bin/env bash
#
# MANUAL_STEPS.tsv のステップのうち、未完了のものだけを順に案内する。
# ログインコマンドの実行やアプリの起動は自動で行い、人はブラウザでの承認や許可の操作だけをする。
#
# 使い方:
#   scripts/setup-steps.sh           # 未完了のステップを順に実行（途中でやめても、再実行で続きから）
#   scripts/setup-steps.sh --status  # 完了状況の一覧だけを表示
# 端末以外から実行されたとき（stdin / stdout が端末でない）は --status と同じ動作になる。
#
# 依存: bash 3.2 以降・sqlite3・defaults・systemextensionsctl・open（いずれも macOS 標準）
set -euo pipefail
cd "$(dirname "$0")/.."
# 新しい Mac では zshrc がまだ読まれておらず、claude / codex に PATH が通っていないことがある
export PATH="$HOME/.local/bin:/opt/homebrew/bin:$PATH"

VSCODE_STATE="$HOME/Library/Application Support/Code/User/globalStorage/state.vscdb"
KARABINER_DRIVER=org.pqrs.Karabiner-DriverKit-VirtualHIDDevice

# ---- ステップごとの処理 ----
# check_<id>: 完了なら 0（出力は捨てられる）。start_<id>: 人の操作が要るところまで進める。
# start がログインコマンドなら終了時点で完了しているが、アプリを開くだけなら人の操作を待つ（open_app）。

check_claude_login() { claude auth status; }
start_claude_login() { claude auth login; }

check_codex_login() { codex login status; }
start_codex_login() { codex login; }

# VS Code の内部状態なので、将来の版で変わりうる（変わると、済んでいても未完了と表示される）
check_vscode_sync() {
  [ -f "$VSCODE_STATE" ] || return 1
  [ "$(sqlite3 -readonly "$VSCODE_STATE" "select value from ItemTable where key = 'sync.enable'")" = true ]
}
start_vscode_sync() { open_app "Visual Studio Code"; }

# 判定できるのはドライバの許可だけ（System & App Protection Override の許可は外部から読めない）
check_karabiner() {
  local extensions
  extensions="$(systemextensionsctl list)" || return 1
  grep -F "$KARABINER_DRIVER" <<< "$extensions" | grep -F '[activated enabled]'
}
start_karabiner() { open_app "Karabiner-Elements"; }

# 判定できるのは初期設定の完了だけ（System & App Protection Override の許可は外部から読めない）
check_raycast() { [ "$(defaults read com.raycast.macos onboardingCompleted)" = 1 ]; }
start_raycast() { open_app "Raycast"; }

# ---- 共通処理 ----

open_app() { # $1: アプリ名
  open -a "$1" || return 1
  printf '    Press Enter when done: '
  # サブシェルで読む: 下の trap が有効なままだと、Ctrl-C を押しても read が中断されない
  (read -r _) || return 1
}

is_done() { "check_$1" >/dev/null 2>&1; }

print_done() { # $1: id  $2: title
  printf '  [done] %s\n' "$2"
  case "$1" in
    karabiner|raycast)
      echo "         (Cannot verify System & App Protection Override. If the app does not work, check it in System Settings.)" ;;
  esac
}

mode=run
case "${1:-}" in
  '') ;;
  --status) mode=status ;;
  *) echo "usage: scripts/setup-steps.sh [--status]" >&2; exit 2 ;;
esac
if [ ! -t 0 ] || [ ! -t 1 ]; then mode=status; fi

remaining=0
# TSV は fd 3 から読む（stdin は、ログインコマンドや Enter 待ちが使うため）
while IFS=$'\t' read -r id title how <&3 || [ -n "$id" ]; do
  case "$id" in ''|'#'*) continue ;; esac
  if is_done "$id"; then
    print_done "$id" "$title"
    continue
  fi
  printf '  [todo] %s\n         %s\n' "$title" "$how"
  if [ "$mode" = run ]; then
    printf '    Press Enter to start, or type s to skip: '
    read -r answer || answer=s
    if [ -z "$answer" ]; then  # 何か入力されたら、打ち間違いでも始めない
      # ログインの途中で Ctrl-C を押しても、そのステップだけをやめて次へ進む
      trap 'echo' INT
      "start_$id" 3<&- || echo "    Did not finish."
      trap - INT
      if is_done "$id"; then
        print_done "$id" "$title"
        continue
      fi
      echo "    Not detected as done yet."
    fi
  fi
  remaining=$((remaining + 1))
done 3< MANUAL_STEPS.tsv

echo ""
if [ "$remaining" -eq 0 ]; then
  echo "All setup steps are done."
else
  echo "$remaining step(s) left. To continue: $PWD/scripts/setup-steps.sh"
fi

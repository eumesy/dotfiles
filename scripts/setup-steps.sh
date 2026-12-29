#!/usr/bin/env bash
#
# MANUAL_STEPS.tsv のステップのうち、未完了のものだけを順に案内する。
# ログインコマンドの実行やアプリの起動は自動で行い、人はブラウザでの承認や許可の操作だけをする。
#
# 使い方:
#   scripts/setup-steps.sh           # 未完了のステップを順に実行（途中でやめても、再実行で続きから）
#   scripts/setup-steps.sh --status  # 完了状況の一覧だけを表示（何も書き換えない）
# 端末以外から実行されたとき（stdin / stdout が端末でない）は --status と同じ動作になる。
#
# 依存: bash 3.2 以降・sqlite3・defaults・systemextensionsctl・plutil・perl・open（いずれも macOS 標準）
set -euo pipefail
cd "$(dirname "$0")/.."
# 新しい Mac では zshrc がまだ読まれておらず、claude / codex / agy に PATH が通っていないことがある
export PATH="$HOME/.local/bin:/opt/homebrew/bin:$PATH"

VSCODE_STATE="$HOME/Library/Application Support/Code/User/globalStorage/state.vscdb"
KARABINER_DRIVER=org.pqrs.Karabiner-DriverKit-VirtualHIDDevice
TAILSCALE_CLI=/Applications/Tailscale.app/Contents/MacOS/Tailscale
TAILSCALE_TIMEOUT=10  # 秒
TAILSCALE_DNS_URL=https://console.tailscale.com/admin/dns
CONFIRMED_DIR="$HOME/.local/state/dotfiles/setup-steps"  # 人が完了を確認したステップの印（ファイル名は id）

# ---- ステップごとの処理 ----
# check_<id>: 完了なら 0（出力は捨てられる）。start_<id>: 人の操作が要るところまで進める。
# start がログインコマンドなら終了時点で完了しているが、アプリを開くだけなら人の操作を待つ（open_app）。
# 完了を機械で判定できないなら、confirm_done で本人に確認し、check は is_confirmed で見る。

# Tailscale が端末名に使うので、Tailscale のログインより前に置く（順番は MANUAL_STEPS.tsv の行の順）
check_hostname() { scripts/set-hostname.sh --check; }
start_hostname() { scripts/set-hostname.sh; }

check_claude_login() { claude auth status; }
start_claude_login() { claude auth login; }

check_codex_login() { codex login status; }
start_codex_login() { codex login; }

check_agy_login() { agy login --status; }
start_agy_login() { agy login; }

# VS Code の内部状態なので、将来の版で変わりうる（変わると、済んでいても未完了と表示される）
check_vscode_sync() {
  [ -f "$VSCODE_STATE" ] || return 1
  [ "$(sqlite3 -readonly "$VSCODE_STATE" "select value from ItemTable where key = 'sync.enable'")" = true ]
}
start_vscode_sync() { open_app "Visual Studio Code"; }

# Chrome のデータは読まず、人が yes と答えたときに残す印だけで判定する。そのため、確認後にプロファイルを
# 消したりログインしたりしても完了のまま（確認し直す方法は print_done が表示する）
check_chrome_ai_profile() { is_confirmed chrome_ai_profile; }
start_chrome_ai_profile() {
  open -a "Google Chrome" || return 1
  confirm_done chrome_ai_profile "Is the AI profile set up as above (own color, sync off, not signed in to Chrome or any Google site)?"
}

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

# 新しい Mac には tailscale コマンドがまだ無いことがあるので、アプリ内の実体を呼ぶ。GUI と兼用の
# 実行ファイルなので、TAILSCALE_BE_CLI=1 で CLI として動かす。応答が無ければ打ち切って失敗とする
tailscale_status() { # $1: 取り出す値のキーパス（plutil の形式）
  TAILSCALE_BE_CLI=1 with_timeout "$TAILSCALE_TIMEOUT" "$TAILSCALE_CLI" status --json --peers=false \
    | plutil -extract "$1" raw -o - -
}

# ログイン済みなら、VPN を一時的に切っていても（Stopped）完了とみなす
check_tailscale() {
  local state
  state="$(tailscale_status BackendState)" || return 1
  case "$state" in Running|Starting|Stopped) return 0 ;; *) return 1 ;; esac
}
start_tailscale() { open_app "Tailscale"; }

# コマンドの置き場所や中身はアプリの版で変わりうるので、install.sh では作らず、アプリの設定画面に任せる
check_tailscale_cli() { command -v tailscale; }
start_tailscale_cli() { open_app "Tailscale"; }

# tailnet 全体の設定なので、1 台で有効にすれば、ほかの端末では最初から完了になる。
# CertDomains は、HTTPS Certificates が有効なときだけ、この端末のドメイン名が入る。
# どちらも手元に届いた設定の値なので、VPN の切断中に変えた分は、接続するまで反映されない
check_tailscale_dns() {
  [ "$(tailscale_status CurrentTailnet.MagicDNSEnabled)" = true ] || return 1
  [ -n "$(tailscale_status CertDomains.0)" ]
}
start_tailscale_dns() { open_and_wait "$TAILSCALE_DNS_URL"; }

check_rex_appearance() { scripts/rex-appearance.sh check; }
start_rex_appearance() { scripts/rex-appearance.sh apply; }

# アプリの内部設定なので、将来の版で変わりうる（読めないときはオンとみなし、注意を表示する）
tailscale_start_on_login_is_off() {
  [ "$(defaults read io.tailscale.ipn.macsys TailscaleStartOnLogin 2>/dev/null)" = 0 ]
}

# ---- 共通処理 ----

# macOS には timeout コマンドが無い。SIGALRM を無視するプログラムもあるので、親から KILL で止める
with_timeout() { # $1: 秒数  $2...: コマンド
  perl -e '
    my $sec = shift;
    my $pid = fork // exit 1;
    if (!$pid) { exec @ARGV; exit 127 }
    $SIG{ALRM} = sub { kill "KILL", $pid };
    alarm $sec;
    waitpid $pid, 0;
    exit($? == 0 ? 0 : 1);
  ' "$@"
}

open_app() { open_and_wait -a "$1"; } # $1: アプリ名

open_and_wait() { # $@: open の引数
  open "$@" || return 1
  printf '    Press Enter when done: '
  # サブシェルで読む: 下の trap が有効なままだと、Ctrl-C を押しても read が中断されない
  (read -r _) || return 1
}

# 機械で判定できないステップ用。yes と入力されたときだけ印を残す（Enter だけ・Ctrl-C・入力の終わりでは残さない）
confirm_done() { # $1: id  $2: 質問
  local answer
  printf '    %s\n    Type yes to confirm, or press Enter to leave it for later: ' "$2"
  # サブシェルで読む理由は open_and_wait と同じ
  answer="$(IFS= read -r line && printf '%s' "$line")" || return 1
  [ "$answer" = yes ] || return 1
  if ! { mkdir -p "$CONFIRMED_DIR" && : > "$CONFIRMED_DIR/$1"; }; then
    echo "    Could not save the confirmation to $CONFIRMED_DIR/$1" >&2
    return 1
  fi
}

is_confirmed() { [ -f "$CONFIRMED_DIR/$1" ]; }

is_done() { "check_$1" >/dev/null 2>&1; }

print_done() { # $1: id  $2: title
  printf '  [done] %s\n' "$2"
  case "$1" in
    chrome_ai_profile)
      echo "         (Based on your confirmation. To check again, run: rm \"$CONFIRMED_DIR/$1\" && \"$PWD/scripts/setup-steps.sh\")" ;;
    karabiner|raycast)
      echo "         (Cannot verify System & App Protection Override. If the app does not work, check it in System Settings.)" ;;
    tailscale)
      tailscale_start_on_login_is_off \
        || echo "         (Start on Login may be on. Turn it off in the Tailscale app settings.)" ;;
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
while IFS=$'\t' read -r id title how substeps <&3 || [ -n "$id" ]; do
  case "$id" in ''|'#'*) continue ;; esac
  if is_done "$id"; then
    print_done "$id" "$title"
    continue
  fi
  printf '  [todo] %s\n         %s\n' "$title" "$how"
  # 4 列目以降（TAB 区切りのまま入る）は、番号つきの小項目として出す
  [ -z "$substeps" ] || awk -F'\t' '{ for (i = 1; i <= NF; i++) printf "         %d. %s\n", i, $i }' <<< "$substeps"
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

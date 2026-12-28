#!/usr/bin/env bash
#
# Rex（端末マルチプレクサ）の見た目を TERMINAL_APPEARANCE.conf（端末共通の preset）に合わせる。キーは Rex の初期設定のまま。
#
# 使い方:
#   scripts/rex-appearance.sh apply    # フォント・ダーク固定・テーマを設定（Remote Control のオン・オフは人が行う）
#   scripts/rex-appearance.sh check    # すべて適用済みで、Remote Control がオフなら 0（常時オンの運用は想定しない）
#
# 仕組み:
#   - フォントと配色は scripts/terminal-appearance.py を通して preset から読む。配色は Ghostty のテーマ形式の
#     一時ファイルにして Rex に取り込ませる（ファイル名が Rex でのテーマ名になる）。取り込みのたびに Rex の
#     テーマが 1 つ増えるので、選択中のテーマが preset と同じ名前・配色なら取り込まない。
#   - フォントサイズは反映しない（Rex の設定のまま）。
#   - 見た目は Rex の init.lua では設定できない（キーなどの設定用）。apply は Rex の公式アクション（rex do）を使う。
#     これは Rex の設定 Remote Control がオンの間しか受け付けられない。オンの間は他のプログラムからも Rex を
#     操作できるため、自動では切り替えず、人が一時的にオンにして、終わったらオフに戻す。
#   - 背景の透過は、内部キーを書いても効かなかったので設定しない（https://github.com/eumesy/dotfiles/issues/2）。
#
# 依存: Rex.app と rex（Brewfile の rex-app）、python3、defaults・plutil・base64・open（macOS 標準）
set -euo pipefail
cd "$(dirname "$0")/.."

REX_DOMAIN=com.superlogical.rex
CONNECT_TIMEOUT=20  # 秒。Rex の起動を待つ上限
SAVE_TIMEOUT=5      # 秒。反映した設定を Rex が保存するまで待つ上限
MAX_PROMPTS=3       # Remote Control の切り替えを確認できないときに、案内を繰り返す回数

preset() { scripts/terminal-appearance.py "$@"; }

rex_pref() { defaults read "$REX_DOMAIN" "$1" 2>/dev/null; } # $1: キー名

# 選択中のダークテーマが、preset と同じ名前・配色なら 0、違うか未設定なら 1、Rex の内部形式を読めなければ 2
theme_is_applied() {
  local selected themes
  selected="$(rex_pref Workspace.darkThemeID)" || return 1
  # 値は JSON を収めた data 型。plutil は data を base64 で出力する
  themes="$(defaults export "$REX_DOMAIN" - | plutil -extract 'Workspace\.customThemes' raw -o - - | base64 -D)" || return 1
  preset rex-theme-check "$selected" <<< "$themes"
}

remote_control_is_on() { [ "$(rex_pref rex.client.remoteControl)" = 1 ]; }

is_applied() {
  local font
  font="$(preset get font-family)" || return 1
  [ "$(rex_pref Workspace.terminalFontName)" = "$font" ] || return 1
  [ "$(rex_pref Workspace.appearance)" = dark ] || return 1
  theme_is_applied
}

# この Mac の Rex.app の client ID（同じサーバーに、スマートフォンなど他の端末の Rex もつながりうる）
local_client() {
  local clients id i=0
  clients="$(rex --autostart=false client ls --json 2>/dev/null)" || return 1
  while id="$(plutil -extract "clients.$i.client_id" raw -o - - <<< "$clients" 2>/dev/null)"; do
    if [ "$(plutil -extract "clients.$i.info.kind" raw -o - - <<< "$clients" 2>/dev/null)" = app ] \
      && [ "$(plutil -extract "clients.$i.principal.transport" raw -o - - <<< "$clients" 2>/dev/null)" = unix ]; then
      printf '%s\n' "$id"
      return 0
    fi
    i=$((i + 1))
  done
  return 1
}

# 起動直後はまだサーバーにつながっていないことがあるので、つながるまで待つ
wait_for_client() {
  local i
  for ((i = 0; i < CONNECT_TIMEOUT; i++)); do
    local_client && return 0
    sleep 1
  done
  echo "rex-appearance: Rex.app is not connected to the local server" >&2
  return 1
}

# Remote Control を人に切り替えてもらい、切り替わったことを確かめる
ask_remote_control() { # $1: ON か OFF
  local i
  for ((i = 0; i < MAX_PROMPTS; i++)); do
    if remote_control_is_on; then [ "$1" != ON ] || return 0; else [ "$1" != OFF ] || return 0; fi
    printf '    In Rex, open Settings (Cmd+,) > General and turn %s Remote Control.\n    Press Enter when done: ' "$1"
    read -r _ || return 1
    sleep 1  # 設定の保存を待つ
  done
  if remote_control_is_on; then [ "$1" = ON ]; else [ "$1" = OFF ]; fi && return 0
  echo "rex-appearance: Remote Control is not $1 yet" >&2
  return 1
}

# 失敗や Ctrl-C で終わるときも、オンのままなら必ず知らせる
warn_if_remote_control_is_on() {
  if remote_control_is_on; then
    printf '\n    WARNING: Remote Control is still ON. Turn it OFF in Rex: Settings (Cmd+,) > General.\n' >&2
  fi
}

# 反映した設定が保存され、読み戻せることを確かめる
wait_until_applied() {
  local i
  for ((i = 0; i < SAVE_TIMEOUT; i++)); do
    is_applied && return 0
    sleep 1
  done
  echo "rex-appearance: the settings were sent to Rex, but could not be confirmed" >&2
  return 1
}

apply() {
  local font theme client theme_state=0
  trap warn_if_remote_control_is_on EXIT
  trap 'exit 130' INT
  preset check >/dev/null  # preset の書き間違いや再生成忘れがあれば、Rex を操作する前に止める
  tmpdir="$(mktemp -d)"  # EXIT trap から参照するので local にしない
  trap 'rm -rf "$tmpdir"; warn_if_remote_control_is_on' EXIT
  # 読めないまま進むと、実行のたびに同じテーマを取り込んでしまう
  theme_is_applied || theme_state=$?
  [ "$theme_state" -le 1 ] || exit 1
  if ! is_applied; then
    font="$(preset get font-family)"
    theme="$tmpdir/$(preset get theme-name)"
    preset theme > "$theme"
    open -a Rex
    ask_remote_control ON
    client="$(wait_for_client)"
    rex -C "$client" do client.setting.terminal.typography.font value="$font" >/dev/null
    rex -C "$client" do client.setting.interface.appearance.scheme value=dark >/dev/null
    theme_is_applied || rex -C "$client" do client.theme.import path="$theme" >/dev/null
    wait_until_applied
    echo "    Applied font, dark mode and theme."
  elif remote_control_is_on; then
    open -a Rex
  fi
  ask_remote_control OFF
}

case "${1:-}" in
  apply) apply ;;
  check) is_applied && ! remote_control_is_on ;;
  *) echo "usage: scripts/rex-appearance.sh apply|check" >&2; exit 2 ;;
esac

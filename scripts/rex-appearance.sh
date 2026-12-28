#!/usr/bin/env bash
#
# Rex（端末マルチプレクサ）の見た目を ghostty/config に合わせる。キーは Rex の初期設定のまま。
#
# 使い方:
#   scripts/rex-appearance.sh window   # 透過率だけを設定（人の操作は不要。install.sh が呼ぶ。反映は Rex を Cmd+Q で終了して開き直したとき）
#   scripts/rex-appearance.sh apply    # フォント・ダーク固定・テーマを設定（Remote Control のオン・オフは人が行う）
#   scripts/rex-appearance.sh check    # すべて適用済みで、Remote Control がオフなら 0（常時オンの運用は想定しない）
#
# 仕組み:
#   - フォント・テーマ・不透明度の値は ghostty/config から読む（SSOT。1 キー 1 行の単純な値だけに対応）。
#     テーマの色は Ghostty.app 同梱のファイルを Rex に取り込ませる。取り込みのたびに Rex のテーマが 1 つ
#     増えるので、選択中のテーマが同じ名前なら取り込まない。
#   - 見た目は Rex の init.lua では設定できない（キーなどの設定用）。apply は Rex の公式アクション（rex do）を使う。
#     これは Rex の設定 Remote Control がオンの間しか受け付けられない。オンの間は他のプログラムからも Rex を
#     操作できるため、自動では切り替えず、人が一時的にオンにして、終わったらオフに戻す。
#   - 透過率にはアクションが無いので、アプリの設定（defaults）に直接書く。Rex 1.0.2 で調べた内部キーなので、
#     将来の版で変わりうる。ブラーは Ghostty と単位が違い換算できないため、Rex の標準値のままにする。
#
# 依存: Rex.app と rex（Brewfile の rex-app）、Ghostty.app、defaults・plutil・base64・open（macOS 標準）
set -euo pipefail
cd "$(dirname "$0")/.."

GHOSTTY_CONFIG=ghostty/config
GHOSTTY_THEMES=/Applications/Ghostty.app/Contents/Resources/ghostty/themes
REX_DOMAIN=com.superlogical.rex
CONNECT_TIMEOUT=20  # 秒。Rex の起動を待つ上限
MAX_PROMPTS=3       # Remote Control の切り替えを確認できないときに、案内を繰り返す回数

ghostty_value() { # $1: キー名
  local value
  value="$(sed -n "s/^$1[[:space:]]*=[[:space:]]*//p" "$GHOSTTY_CONFIG" | sed 's/[[:space:]]*$//')"
  if [ -z "$value" ] || [ "$(wc -l <<< "$value")" -ne 1 ]; then
    echo "rex-appearance: expected exactly one '$1' in $GHOSTTY_CONFIG" >&2
    return 1
  fi
  printf '%s\n' "$value"
}

rex_pref() { defaults read "$REX_DOMAIN" "$1" 2>/dev/null; } # $1: キー名

# 選択中のダークテーマが、Ghostty から取り込んだ $1 なら 0
theme_is() { # $1: テーマ名
  local selected themes id i=0
  selected="$(rex_pref Workspace.darkThemeID)" || return 1
  # 値は JSON を収めた data 型。plutil は data を base64 で出力する
  themes="$(defaults export "$REX_DOMAIN" - | plutil -extract 'Workspace\.customThemes' raw -o - - | base64 -D)" || return 1
  while id="$(plutil -extract "$i.id" raw -o - - <<< "$themes" 2>/dev/null)"; do
    if [ "$id" = "$selected" ]; then
      [ "$(plutil -extract "$i.source.ghosttyFile.fileName" raw -o - - <<< "$themes" 2>/dev/null)" = "$1" ]
      return
    fi
    i=$((i + 1))
  done
  return 1
}

remote_control_is_on() { [ "$(rex_pref rex.client.remoteControl)" = 1 ]; }

is_applied() {
  local font theme
  font="$(ghostty_value font-family)" || return 1
  theme="$(ghostty_value theme)" || return 1
  [ "$(rex_pref Workspace.terminalFontName)" = "$font" ] || return 1
  [ "$(rex_pref Workspace.appearance)" = dark ] || return 1
  theme_is "$theme"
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

apply() {
  local font theme client
  trap warn_if_remote_control_is_on EXIT
  trap 'exit 130' INT
  window_is_applied || window
  if ! is_applied; then
    font="$(ghostty_value font-family)"
    theme="$(ghostty_value theme)"
    [ -f "$GHOSTTY_THEMES/$theme" ] || { echo "rex-appearance: theme not found: $GHOSTTY_THEMES/$theme" >&2; exit 1; }
    open -a Rex
    ask_remote_control ON
    client="$(wait_for_client)"
    rex -C "$client" do client.setting.terminal.typography.font value="$font" >/dev/null
    rex -C "$client" do client.setting.interface.appearance.scheme value=dark >/dev/null
    theme_is "$theme" || rex -C "$client" do client.theme.import path="$GHOSTTY_THEMES/$theme" >/dev/null
    echo "    Applied font, dark mode and theme."
  elif remote_control_is_on; then
    open -a Rex
  fi
  ask_remote_control OFF
}

window_transparency() {
  local opacity
  opacity="$(ghostty_value background-opacity)" || return 1
  awk -v o="$opacity" 'BEGIN { if (o !~ /^(0?\.[0-9]+|[01](\.0*)?)$/) exit 1; printf "%.0f", (1 - o) * 100 }' \
    || { echo "rex-appearance: unexpected background-opacity: $opacity" >&2; return 1; }
}

window() {
  local transparency
  transparency="$(window_transparency)"
  defaults write "$REX_DOMAIN" Workspace.usesAdvancedCustomization -bool true  # オフだと透過率が使われない
  defaults write "$REX_DOMAIN" Workspace.windowTransparencyPercent -int "$transparency"
}

window_is_applied() {
  local transparency
  transparency="$(window_transparency)" || return 1
  [ "$(rex_pref Workspace.usesAdvancedCustomization)" = 1 ] || return 1
  [ "$(rex_pref Workspace.windowTransparencyPercent)" = "$transparency" ]
}

case "${1:-}" in
  window) window ;;
  apply) apply ;;
  check) window_is_applied && is_applied && ! remote_control_is_on ;;
  *) echo "usage: scripts/rex-appearance.sh window|apply|check" >&2; exit 2 ;;
esac

#!/usr/bin/env bash
#
# APPS.tsv の login 列が yes のアプリをすべて開く。
# LaunchAgent（macos/com.eumesy.dotfiles-login-apps.plist）がログイン時に 1 回実行する。
# アプリごとに LaunchAgent を作らないのは、対象の追加・削除を APPS.tsv の編集だけで済ませるため。
#
# 使い方: scripts/dotfiles-login-apps.sh（手動実行も可）
# 依存: awk・open（macOS 標準）
set -euo pipefail
cd "$(dirname "$0")/.."

apps="$(awk -F'\t' '$2 == "yes" { print $1 }' APPS.tsv)"
while IFS= read -r app; do
  [ -n "$app" ] || continue
  # -g: 前面に出さない。1 つ失敗しても残りは開く
  open -g "/Applications/$app.app" || echo "[$(date '+%F %T')] failed to open: $app" >&2
done <<< "$apps"

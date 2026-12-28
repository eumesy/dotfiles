#!/usr/bin/env bash
#
# TSV（SSOT）から README の生成ブロックを作る。GitHub の Markdown には他ファイルを取り込む
# 機能が無いため、内容を README に書き込んでおく。
#
#   APPS.tsv         → <!-- APPS:BEGIN ... -->         〜 <!-- APPS:END -->         の間（表）
#   MANUAL_STEPS.tsv → <!-- MANUAL_STEPS:BEGIN ... --> 〜 <!-- MANUAL_STEPS:END --> の間（番号つきリスト）
#
# 使い方:
#   scripts/gen-readme.sh          # README を書き換える（in-place）
#   scripts/gen-readme.sh --check  # README が TSV と同期していなければ非 0 で終了
#                                  # （ファイルは変更しない）
#
# 対象は、このスクリプトの 1 つ上のディレクトリにある README.md と TSV。pre-commit hook は
# staged 版の一式を一時ディレクトリに展開し、そこのこのスクリプトを実行して検査する。
#
# 依存: bash・awk・sed・diff・mktemp（いずれも macOS 標準）。
set -euo pipefail
cd "$(dirname "$0")/.."

README=README.md

render_apps() {
  awk -F'\t' '
    { gsub(/\|/, "\\|") }
    NR == 1 { print "| " $1 " | " $2 " | " $3 " | " $4 " | " $5 " |"; print "|---|:-:|:-:|---|---|"; next }
    {
      for (i = 2; i <= 5; i++) if ($i == "-") $i = ""
      n = split($4, paths, " "); links = ""
      for (i = 1; i <= n; i++) links = links (i > 1 ? "<br>" : "") "[`" paths[i] "`](" paths[i] ")"
      print "| " $1 " | " $2 " | " $3 " | " links " | " $5 " |"
    }' APPS.tsv
}

render_manual_steps() {
  local n=0 id title how substeps
  while IFS=$'\t' read -r id title how substeps || [ -n "$id" ]; do
    case "$id" in ''|'#'*) continue ;; esac
    n=$((n + 1))
    printf '%d. **%s**: %s\n' "$n" "$title" "$how"
    # 4 列目以降（TAB 区切りのまま入る）は小項目。字下げは、番号が 2 桁の項目でも入れ子になる 4 文字
    [ -z "$substeps" ] || awk -F'\t' '{ for (i = 1; i <= NF; i++) printf "    %d. %s\n", i, $i }' <<< "$substeps"
  done < MANUAL_STEPS.tsv
}

# $tmpdir/README.md のマーカー間を、render コマンドの出力で置き換える（マーカーは残す）
replace_block() { # $1: マーカー名（英大文字と _ のみ）  $2: render コマンド
  local begin="<!-- $1:BEGIN" end="<!-- $1:END" file="$tmpdir/README.md" begin_ln end_ln
  # マーカーがちょうど 1 つずつ、かつ BEGIN が END より前にあることを確認する
  if [ "$(grep -cF "$begin" "$file")" != 1 ] || [ "$(grep -cF "$end" "$file")" != 1 ]; then
    echo "ERROR: $README に $1 の BEGIN/END マーカーが 1 つずつ必要です" >&2
    exit 2
  fi
  begin_ln="$(grep -nF "$begin" "$file" | cut -d: -f1)"
  end_ln="$(grep -nF "$end" "$file" | cut -d: -f1)"
  if [ "$begin_ln" -ge "$end_ln" ]; then
    echo "ERROR: $README の $1 の BEGIN マーカーが END より後ろにあります" >&2
    exit 2
  fi
  # 前後に空行を入れて Markdown として確実に描画させる
  { sed -n "1,${begin_ln}p" "$file"; echo ""; "$2"; echo ""; sed -n "${end_ln},\$p" "$file"; } > "$tmpdir/new.md"
  mv "$tmpdir/new.md" "$file"
}

tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT
cp "$README" "$tmpdir/README.md"
replace_block APPS render_apps
replace_block MANUAL_STEPS render_manual_steps

if [ "${1:-}" = "--check" ]; then
  if ! diff -q "$tmpdir/README.md" "$README" >/dev/null; then
    echo "NG: $README が APPS.tsv / MANUAL_STEPS.tsv と同期していません。scripts/gen-readme.sh を実行してください" >&2
    exit 1
  fi
  echo "OK: $README は APPS.tsv / MANUAL_STEPS.tsv と同期しています"
else
  cat "$tmpdir/README.md" > "$README"
  echo "generated: $README の生成ブロックを APPS.tsv / MANUAL_STEPS.tsv から再生成しました"
fi

#!/usr/bin/env bash
#
# install.sh の冪等性 lint（静的チェック）と、APPS.tsv・MANUAL_STEPS.tsv の形式チェック
#
# 「何度実行しても安全」を証明するものではなく、非冪等になりがちな
# 書き方を機械的に検出するヒューリスティック。ステップを追加・変更したら、
# これに加えて「2 回目の実行で何が起こるか」を必ず確認すること。
#
# 使い方:
#   scripts/lint-install.sh
#   （install.sh / APPS.tsv / MANUAL_STEPS.tsv / setup-steps.sh をコミットする際は pre-commit hook からも自動実行される）
set -euo pipefail
cd "$(dirname "$0")/.."

target=install.sh
fail=0

# コメント行を除いた実行行を、行番号付きで取り出す
lines() { grep -n '' "$target" | grep -vE '^[0-9]+:[[:space:]]*#'; }

check() { # check <説明> <検出行>
  local desc=$1 hits=$2
  if [ -n "$hits" ]; then
    echo "NG: $desc"
    echo "$hits" | sed 's/^/      /'
    fail=1
  fi
}

check "『>>』による追記は冪等でない（実行ごとに内容が増える）" \
  "$(lines | grep -E '>>' || true)"

check "『ln -s』は『ln -sfn』にする（-f なしは 2 回目に失敗する）。guard 付きで使う場合は同一行に『||』で書く" \
  "$(lines | grep -E 'ln -s' | grep -v 'ln -sfn' | grep -vE '\|\|' || true)"

check "『mkdir』は『mkdir -p』にする（既存ディレクトリで失敗しないように）" \
  "$(lines | grep -E '\bmkdir\b' | grep -v -- '-p' || true)"

check "『mv』は存在 guard 付きの .bak バックアップ以外で使わない（2 回目に元ファイルが無い）" \
  "$(lines | grep -E '\bmv\b' | grep -v '\.bak' || true)"

check "パッケージは install.sh に直接書かず Brewfile に追加する" \
  "$(lines | grep -E '\bbrew (install|tap)\b' || true)"

if ! grep -q 'set -euo pipefail' "$target"; then
  echo "NG: set -euo pipefail が無い"
  fail=1
fi

# APPS.tsv: 書き間違い（Yes・列ずれ・消えた設定ファイル）は黙って無視されるため、ここで検出する
check "APPS.tsv は見出し行が app login dock settings note、全行 5 列（空欄は -）、login / dock は yes か - で書く" \
  "$(awk -F'\t' 'NR == 1 && $0 != "app\tlogin\tdock\tsettings\tnote" { print NR ": " $0 }
      NR > 1 { bad = NF != 5 || $2 !~ /^(yes|-)$/ || $3 !~ /^(yes|-)$/
      for (i = 1; i <= NF; i++) if ($i == "") bad = 1
      if (bad) print NR ": " $0 }' APPS.tsv || echo "cannot read APPS.tsv")"
missing=""
for path in $(awk -F'\t' 'NR > 1 && $4 != "-" { print $4 }' APPS.tsv); do
  [ -e "$path" ] || missing="$missing$path "
done
check "APPS.tsv の settings 列のパスが repo に無い" "$missing"

# MANUAL_STEPS.tsv: 列の欠けと、対応する関数の書き忘れを検出する
check "MANUAL_STEPS.tsv は全行 3 列以上（id は英小文字・数字・_）で、空欄を作らない" \
  "$(awk -F'\t' '/^#/ || $0 == "" { next }
      { bad = NF < 3 || $1 !~ /^[a-z0-9_]+$/
      for (i = 1; i <= NF; i++) if ($i ~ /^[[:space:]]*$/) bad = 1
      if (bad) print NR ": " $0 }' MANUAL_STEPS.tsv || echo "cannot read MANUAL_STEPS.tsv")"
undefined=""
for id in $(awk -F'\t' '!/^#/ && $0 != "" { print $1 }' MANUAL_STEPS.tsv); do
  for fn in "check_$id" "start_$id"; do
    grep -q "^$fn() {" scripts/setup-steps.sh || undefined="$undefined$fn "
  done
done
check "MANUAL_STEPS.tsv の id に対応する関数が scripts/setup-steps.sh に無い" "$undefined"

if [ "$fail" -eq 0 ]; then
  echo "OK: $target は冪等性 lint をパス"
else
  echo ""
  echo "冪等な書き方の例は $target 内の既存ステップを参照。"
  exit 1
fi

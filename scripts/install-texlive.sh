#!/usr/bin/env bash
#
# TeX Live の最新の年次版を、公式の install-tl で導入する（全パッケージ、ドキュメントとソースなし）
#
# 背景:
#   MacTeX の pkg（mactex-no-gui）は 6.9GB あり、その約 2/3 が使わないドキュメント。中身も春の時点で固定なので、
#   入れた直後の tlmgr update で千件以上を取り直すことになる。install-tl は最新版を直接取得する（約 1.9GB）。
#
# 流れ:
#   1. install-tl を取得し、TeX Live の署名鍵（指紋を下の CONFIG に固定）で署名を検証する
#   2. /usr/local/texlive と /Library/TeX を自分の所有で用意する（パスワードが要るのはここだけ）
#   3. /usr/local/texlive/<年> に導入する
#   4. 成功したら /Library/TeX/texbin を新しい版に向ける
#
# 使い方:
#   scripts/install-texlive.sh   # 初回は install.sh が呼ぶ。年次版の入れ替えでは手で実行する
#
# 再実行: 最新の年次版を導入済みなら何もしない。中断した導入は消して最初からやり直す。古い年次版は残す。
# 依存: curl・perl・shasum・tar（macOS 標準）、gpg（Brewfile の gnupg）。
#       gpg が PATH にあると、install-tl と tlmgr もパッケージ一覧の署名を検証する。
set -euo pipefail

# ---- CONFIG ----
CTAN_TLNET_URL=https://mirror.ctan.org/systems/texlive/tlnet   # 近いミラーに転送される
SIGNING_KEY_URL=https://tug.org/texlive/files/texlive.asc
SIGNING_KEY_FINGERPRINT=C78B82D8C79512F79CC0D7C80D5E5D9106BAB6BC   # https://tug.org/texlive/verify.html
TEXLIVE_ROOT=/usr/local/texlive      # MacTeX・install-tl の既定と同じ場所
TEX_LINK_DIR=/Library/TeX            # MacTeX と同じ場所。VS Code の設定や research-env が texbin を参照する
PATHS_FILE=/etc/paths.d/TeX          # path_helper が読む。これも MacTeX と同じ
MACTEX_CASK_DIR=/opt/homebrew/Caskroom/mactex-no-gui
INSTALLER=install-tl-unx.tar.gz

die() { echo "error: $*" >&2; exit 1; }

# 同時に 2 つ動くと、導入中のツリーを「中断した導入」とみなして消してしまう。ロックはプロセスが終われば外れる
if [ -z "${INSTALL_TEXLIVE_LOCKED:-}" ]; then
  INSTALL_TEXLIVE_LOCKED=1 exec /usr/bin/lockf -k -t 0 "${TMPDIR:-/tmp}/install-texlive.lock" "$0"
fi

# TEXMFROOT 等や TEXLIVE_INSTALL_* があると、install-tl の導入先や tlmgr の参照先が変わる
unset $(compgen -e | grep -E '^(TEXMF|TEXLIVE_|TL_)' || true)

command -v gpg >/dev/null 2>&1 || die "gpg not found. Run: brew install gnupg"
# cask を後から消すと /Library/TeX ごと消えるので、先に消してもらう
if [ -d "$MACTEX_CASK_DIR" ]; then
  die "MacTeX is installed by Homebrew. Remove it first: brew uninstall --cask mactex-no-gui"
fi

work="$(mktemp -d "${TMPDIR:-/tmp}/install-texlive.XXXXXX")"
trap 'rm -rf "$work"' EXIT

# ---- 1. 取得と検証 ----
echo "==> Downloading the TeX Live installer..."
# 転送先を 1 つに決めてから使う（ファイルごとに別のミラーへ飛ぶと、更新時刻の差で検証が合わないため）
mirror="$(curl -fsSL -o "$work/$INSTALLER.sha512" -w '%{url_effective}' "$CTAN_TLNET_URL/$INSTALLER.sha512")"
mirror="${mirror%/"$INSTALLER.sha512"}"
curl -fsSL -o "$work/$INSTALLER.sha512.asc" "$mirror/$INSTALLER.sha512.asc"
curl -fsSL -o "$work/$INSTALLER" "$mirror/$INSTALLER"
curl -fsSL -o "$work/key.asc" "$SIGNING_KEY_URL"

mkdir -m 700 "$work/gnupg"
gpg_tmp() { gpg --homedir "$work/gnupg" --batch --quiet --no-autostart "$@"; }
gpg_tmp --import "$work/key.asc"
status="$(gpg_tmp --status-fd 1 --verify "$work/$INSTALLER.sha512.asc" "$work/$INSTALLER.sha512" 2>/dev/null)" \
  || die "bad signature on the installer checksum ($mirror)"
# VALIDSIG の最後の欄が主鍵の指紋。期限切れ・失効した鍵の署名では GOODSIG が出ない
grep -q "^\[GNUPG:\] GOODSIG " <<<"$status" || die "the signing key is expired or revoked ($mirror)"
grep -qE "^\[GNUPG:\] VALIDSIG .* $SIGNING_KEY_FINGERPRINT\$" <<<"$status" \
  || die "the installer is not signed by the TeX Live key ($mirror)"
(cd "$work" && shasum -a 512 -c "$INSTALLER.sha512" >/dev/null) || die "installer checksum mismatch ($mirror)"

mkdir "$work/installer"
tar xzf "$work/$INSTALLER" -C "$work/installer" --strip-components 1
year="$(sed -nE '1s/.* version (20[0-9]{2})$/\1/p' "$work/installer/release-texlive.txt")"
[ -n "$year" ] || die "could not read the TeX Live release year"

texdir="$TEXLIVE_ROOT/$year"
bindir="$texdir/bin/universal-darwin"
incomplete="$TEXLIVE_ROOT/.$year.incomplete"   # 導入の途中であることの印

# ---- 2. 置き場所の用意 ----
if [ ! -O "$TEXLIVE_ROOT" ] || [ ! -O "$TEX_LINK_DIR" ] || [ ! -e "$PATHS_FILE" ]; then
  echo "==> Preparing $TEXLIVE_ROOT and $TEX_LINK_DIR (asks for your password)..."
  sudo install -d -o "$(id -un)" "$TEXLIVE_ROOT" "$TEX_LINK_DIR"
  sudo tee "$PATHS_FILE" >/dev/null <<<"$TEX_LINK_DIR/texbin"
fi

if [ -d "$texdir" ] && [ ! -e "$incomplete" ]; then
  [ -x "$bindir/tlmgr" ] || die "$texdir exists but has no tlmgr. Check it and remove it by hand"
  if [ "$(readlink "$TEX_LINK_DIR/texbin" || true)" = "$bindir" ]; then
    echo "==> TeX Live $year is already installed"
    exit 0
  fi
fi

# ---- 3. 導入 ----
if [ ! -d "$texdir" ] || [ -e "$incomplete" ]; then
  echo "==> Installing TeX Live $year (about 2 GB)..."
  touch "$incomplete"
  rm -rf "$texdir"
  # --no-continue: 既定では、取得できないパッケージがあっても成功扱いになる
  # 失敗時の記録（install-tl.log など）はカレントディレクトリにも書かれるので、リポジトリの外で実行する
  (cd "$TEXLIVE_ROOT" && /usr/bin/perl "$work/installer/install-tl" --no-interaction --repository="$mirror" \
      --texdir="$texdir" --texmflocal="$TEXLIVE_ROOT/texmf-local" \
      --scheme=full --no-doc-install --no-src-install --paper=a4 \
      --no-continue --verify-downloads) \
    || die "install-tl failed. See install-tl.log in $texdir or $TEXLIVE_ROOT, then run this script again (it starts over)"
  [ -x "$bindir/tlmgr" ] || die "install-tl finished but $bindir/tlmgr is missing"
  # 導入に使ったミラーが以後の取得先として保存されるので、毎回近いミラーを選ぶ URL に戻す
  "$bindir/tlmgr" option repository "$CTAN_TLNET_URL"
  rm -f "$incomplete"
fi

# ---- 4. 切り替え ----
ln -sfn "$bindir" "$TEX_LINK_DIR/texbin"
echo "==> TeX Live $year is ready. Open a new terminal to use it"
for old in "$TEXLIVE_ROOT"/20[0-9][0-9]; do
  if [ "$old" != "$texdir" ]; then echo "    Old release kept: $old (delete it when you no longer need it)"; fi
done

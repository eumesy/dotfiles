#!/usr/bin/env bash
#
# 新しい Mac のセットアップスクリプト
#
# 規約: 各ステップは再実行しても安全（冪等）に書く。ステップを追加・変更したら
#       scripts/lint-install.sh を実行し、「2 回目の実行で何が起こるか」も確認する。
#
# 使い方:
#   xcode-select --install   # 事前に一度だけ
#   git clone https://github.com/<you>/dotfiles.git ~/dotfiles
#   ~/dotfiles/install.sh
#
set -euo pipefail

# スクリプト自身が置かれているディレクトリ（= dotfiles リポジトリ）に移動
cd "$(dirname "$0")"

# macos/<label>.plist（ひな形）の __HOME__ を実パスに置換し、~/Library/LaunchAgents に配置する。
# launchd は $HOME を展開せず、symlink の plist は読まれないことがあるため、実体を生成する。
# 毎回上書きするので冪等。検証を通ってから書き込み、生成失敗で既存の plist を壊さない
place_launch_agent() { # $1: label
  local plist
  plist="$(sed "s|__HOME__|$HOME|g" "macos/$1.plist")"
  printf '%s\n' "$plist" | plutil -lint -s -
  mkdir -p "$HOME/Library/LaunchAgents"
  printf '%s\n' "$plist" > "$HOME/Library/LaunchAgents/$1.plist"
}

# ---- 0. GitHub で改名した repo に、この Mac の clone を追従させる（対象は REPO_RENAMES.tsv）----
# 改名が要るのに Claude が起動中なら、案内を出してここで止まる。後のステップ（ghq get・リンクの作成）が
# 新しい名前を使うので、最初に行う。旧名の symlink は最後のステップで消す
scripts/repo-renames.sh move

# ---- 1. Homebrew ----
if ! command -v brew >/dev/null 2>&1; then
  echo "==> Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
eval "$(/opt/homebrew/bin/brew shellenv)"

# ---- 2. Packages ----
echo "==> brew bundle (installs and updates; \"Skipping\" means installed, nothing for brew to update)..."
# --verbose: 付けないと、導入が終わるまで何も表示されず、止まったように見える。
# --quiet: 導入済みのパッケージごとに「Skipping」と重ねて出る「Using」の行と、最後の完了メッセージを消す（進み具合とエラーは表示される）
# 1 つのアプリの失敗で残りのステップまで止めない。途中で止まった場合も含め、終了時にもう一度知らせる
brew_failed=""
orca_note=""
report_brew_failure() {
  [ -n "$brew_failed" ] || return 0
  echo ""
  echo "==> brew bundle failed, so some apps are missing and the steps that need them were skipped."
  [ -z "$orca_note" ] || echo "    0. Quit Orca (Cmd+Q) first. The command below would try to update it"
  echo "    1. Retry and see the error:  brew bundle --verbose --file=\"$HOME/dotfiles/Brewfile\""
  echo "    2. After it succeeds, run:   ~/dotfiles/install.sh"
}
trap report_brew_failure EXIT
# Orca の起動中に brew が Orca を更新すると、ダウンロード後の「Extracting」のまま進まなくなることがある
# （2026-12-31 に MBA で発生。Orca を終了したら進んだ）。Orca は自分で更新する（cask の auto_updates）ので、
# 起動中は brew の対象から外す。動かしている agent を止めずに済む
ORCA_CASK="stablyai/orca/orca"  # Brewfile での名前
if pgrep -aqx Orca; then
  export HOMEBREW_BUNDLE_CASK_SKIP="${HOMEBREW_BUNDLE_CASK_SKIP:-} $ORCA_CASK"
  orca_note="==> Orca is running, so brew skips it: updating Orca while it runs can hang at \"Extracting\".
    Orca updates itself. To let brew update it, quit Orca (Cmd+Q) and re-run ~/dotfiles/install.sh"
  echo "$orca_note"
fi
brew bundle --verbose --quiet --file=Brewfile || {
  brew_status=$?
  [ "$brew_status" -ne 130 ] || exit 130  # Ctrl-C。brew は終了コードで返すだけなので、ここで止めないと次へ進んでしまう
  brew_failed=1
}
# 後のステップに欠かせないものが無ければ、ここで止める
for cmd in gh ghq; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "==> $cmd is missing. Cannot continue" >&2; exit 1; }
done

# ---- 3. TeX の導入・設定・更新 ----
# 導入は TeX が無いときだけ。MacTeX を導入済みの Mac はそのまま使う。年次版の入れ替えは手で行う（README「TeX パッケージの追加と更新」）
if [ ! -x /Library/TeX/texbin/tlmgr ]; then
  scripts/install-texlive.sh || echo "==> TeX Live installation failed. Re-run install.sh to try again"
fi

# TeX Live のツリーを自分の所有にし、tlmgr を sudo なしで使う（/opt/homebrew と同じ形）。パスワードが要るのは
# 自分の所有でないファイルがあるときだけ（初回、年次版の入れ替え後、sudo で tlmgr を使った後）。
# 1 人で使う Mac が前提。自分の権限で書き換えられるので、TeX のコマンドを sudo で実行しないこと。
# sudoers の NOPASSWD は、tlmgr 経由で任意のコマンドを root で動かせてしまうため使わない。
# 更新は一覧（--list、変更なし）で差分を確かめ、あるときだけ行う
setup_tex() {
  local root local_tree foreign paper list pending
  # 環境変数の TEXMFROOT 等は kpsewhich の結果を上書きするので外す。chown -R に渡すため、想定外のパスなら何もしない
  root="$(env -u TEXMFROOT -u TEXMFLOCAL kpsewhich -var-value=TEXMFROOT || true)"
  local_tree=/usr/local/texlive/texmf-local
  if [[ ! "$root" =~ ^/usr/local/texlive/20[0-9][0-9]$ ]] || [ ! -d "$root" ] || [ ! -d "$local_tree" ]; then
    echo "==> Unexpected TeX Live location: '$root'. Skipping TeX setup"
    return 0
  fi

  # tlpdb などの 1 ファイルでは、sudo で混ざった root 所有を検出できないため全体を見る（約 26 万件で 2 秒ほど）。
  # symlink の置き換えに要るのは親ディレクトリの権限なので、symlink 自体の所有者は見ない
  foreign="$(find "$root" "$local_tree" ! -type l ! -user "$(id -un)" -print -quit)"
  if [ -n "$foreign" ]; then
    echo "==> Making TeX Live writable without sudo (asks for your password)..."
    if ! sudo chown -R "$(id -un)" "$root" "$local_tree"; then
      echo "==> Could not change the owner of TeX Live. Skipping TeX setup; re-run install.sh to try again"
      return 0
    fi
  fi

  if ! paper="$(tlmgr paper)"; then
    echo "==> Could not check the TeX paper size"
  elif grep -qiv ': a4$' <<<"$paper"; then  # -i: ConTeXt だけ「A4」と大文字で返す。設定し直すと全フォーマットの再生成が走り遅い
    tlmgr paper a4 || echo "==> Failed to set the TeX paper size to a4"
  fi

  echo "==> Checking TeX Live updates..."
  if ! list="$(tlmgr --machine-readable update --list --self --all)"; then
    echo "==> Could not check TeX Live updates (see the message above). Skipping"
    return 0
  fi
  # 2 列目が状態。d=削除 u=更新 a=自動追加。f（手元で削除済み）と r（手元が新しい）は更新しても残るので数えない
  pending="$(awk -F'\t' '$2 ~ /^[dua]$/ { n++ } END { print n + 0 }' <<<"$list")"
  if [ "$pending" -eq 0 ]; then
    echo "==> TeX Live is up to date"
    return 0
  fi
  echo "==> Updating TeX Live ($pending packages)..."
  tlmgr update --self --all || echo "==> TeX Live update failed. Re-run install.sh to try again"
}
if [ -x /Library/TeX/texbin/tlmgr ]; then
  eval "$(/usr/libexec/path_helper)"
  setup_tex
fi

# ---- 4. VS Code extensions ----
# （普段は Settings Sync が拡張も同期するが、Sync 未ログインでも動くように）
if command -v code >/dev/null 2>&1; then
  echo "==> Installing VS Code extensions..."
  code --install-extension James-Yu.latex-workshop
  code --install-extension tuttieee.emacs-mcx
  code --install-extension anthropic.claude-code
  code --install-extension openai.chatgpt  # Codex - OpenAI's coding agent
fi

# ---- 5. VS Code settings を symlink ----
VSCODE_USER="$HOME/Library/Application Support/Code/User"
mkdir -p "$VSCODE_USER"
for f in settings.json keybindings.json; do
  if [ -f "$VSCODE_USER/$f" ] && [ ! -L "$VSCODE_USER/$f" ]; then
    echo "==> Backing up existing $f -> $f.bak"
    mv "$VSCODE_USER/$f" "$VSCODE_USER/$f.bak"
  fi
  ln -sfn "$PWD/vscode/$f" "$VSCODE_USER/$f"
done

# ---- 6. git ----
# 未設定だと、git が「ユーザー名@ホスト名」を commit の author にしてしまう（Mac の名前を変えると author も変わる）。
# 名前（user.name）は、macOS のアカウントのフルネームが使われるので設定しない
git config --global user.email sho.yokoi@gmail.com
git config --global credential.helper osxkeychain
# リポジトリ同梱の git hooks を有効化（pre-commit で install.sh の冪等性 lint）
git config core.hooksPath scripts/githooks
# GitHub への push だけ HTTPS 経由にする（fetch/clone は従来どおり ssh のまま）。
# ssh はプロキシ型サンドボックス（Claude Code 等）を通れないことがあるため。
# 認証は下の gh auth login で Keychain に保存したトークンを使う。トークンが Keychain にある
# 都合上、サンドボックス内からは取り出せないので、Claude からの push はサンドボックス外実行（要承認）になる
git config --global url."https://github.com/".pushInsteadOf "git@github.com:"
# github.com の credential helper を gh にする（他ホスト用の osxkeychain は Overleaf 等でそのまま使う）。
# login より前に置く: 設定済みなら login 中の「Authenticate Git with ...?」の質問が出ない。
# --force は未ログインでも設定するため
gh auth setup-git --hostname github.com --force
# GitHub へのログイン。ステップ 7 と 23 が private repo を https で clone するため、
# その前に済ませる（未ログインだと git が username / password を求めるが、password では通らない）。
# ログイン済みなら何もしない。失敗時は後続の clone も失敗するので、ここで止める。
# status は通信障害でも失敗するため、理由が分かるよう出力を表示する
if ! gh_status="$(gh auth status --active --hostname github.com 2>&1)"; then
  printf '%s\n' "$gh_status"
  if [ ! -t 0 ]; then
    # 端末が無いと gh は承認を待ち続けるので、先に止める
    echo "==> GitHub login required. Re-run install.sh in a terminal." >&2
    exit 1
  fi
  # 経緯を忘れていてもこの表示だけで進められるように書く
  cat <<'MSG'

==> GitHub login required (once per Mac)
    Why:  later steps clone private repos (eumesy/ai, eumesy/research-env, etc.).
          No GitHub password is needed in this terminal.
    How:  1. A one-time code (XXXX-XXXX) appears below. It is also copied to the clipboard.
          2. Press Enter here. The browser opens "Authorize your device".
             (If it does not open, go to https://github.com/login/device)
          3. Paste the code. If pasting fails (e.g. over Screen Sharing), type it by hand.
          4. Click Continue, then Authorize. Keep this terminal open;
             install.sh continues by itself.
    If it fails or the code expires: press Ctrl-C and run install.sh again (safe to re-run).

MSG
  gh auth login --hostname github.com --git-protocol https --web --clipboard
fi
# git-split-diffs（Brewfile）を git の pager にして diff/show/log -p を GitHub 風の
# side-by-side・シンタックスハイライト表示にする。ターミナル内で完結する（VS Code を開かない）。
# less -RFX で色を保ちつつ、1 画面に収まる差分はページャを介さず表示する（git-split-diffs 公式の推奨）。
# 旧 delta 設定（interactive.diffFilter / delta.*）は既存マシンに残ると、delta 削除後に
# git add -p 等が壊れるため撤去する（--unset-all/--remove-section はキー不在時 exit 5 で
# set -e を殺すので || true でガード。未設定の新規マシンでは no-op）
git config --global --unset-all interactive.diffFilter 2>/dev/null || true
git config --global --remove-section delta 2>/dev/null || true
if command -v git-split-diffs >/dev/null 2>&1; then  # 導入に失敗していると、git diff や git log が表示できなくなる
  git config --global core.pager 'git-split-diffs --color | less -RFX'
fi
# グローバル gitignore（.DS_Store 等）。core.excludesFile 未設定時に git が
# 標準で読む ~/.config/git/ignore へ symlink する
mkdir -p "$HOME/.config/git"
if [ -f "$HOME/.config/git/ignore" ] && [ ! -L "$HOME/.config/git/ignore" ]; then
  echo "==> Backing up existing ~/.config/git/ignore -> ignore.bak"
  mv "$HOME/.config/git/ignore" "$HOME/.config/git/ignore.bak"
fi
ln -sfn "$PWD/git/ignore" "$HOME/.config/git/ignore"

# ---- 7. Claude Code: CLI 本体と設定リポジトリ ----
# CLI は公式 native installer で ~/.local/bin/claude に導入する（自己更新型なので
# brew 管理外。デスクトップ版 Claude.app は Brewfile の cask "claude" で導入済み）。
# PATH は zsh/zshrc の先頭行で ~/.local/bin を通している。導入済みなら何もしない
# （installer が rc ファイルへ PATH を追記するのを避ける意味でも guard する）。
if [ ! -x "$HOME/.local/bin/claude" ] && ! command -v claude >/dev/null 2>&1; then
  echo "==> Installing Claude Code CLI..."
  curl -fsSL https://claude.ai/install.sh | bash
fi
# AI 環境のリポジトリ (eumesy/ai) を clone して、Claude Code の設定を symlink。
# 実体は https://github.com/eumesy/ai（CLAUDE.md / settings.json / skills / themes）。
# ghq get -u は未 clone なら clone、clone 済みなら pull（冪等）。
ghq get -u github.com/eumesy/ai
CLAUDE_REPO="$(ghq root)/github.com/eumesy/ai"
mkdir -p "$HOME/.claude"
# 正しいリンクは張り直さない。Claude の起動中に張り替えると、sandbox がリンクを隔離し、設定が外れることがある
for f in CLAUDE.md settings.json; do
  if [ -f "$HOME/.claude/$f" ] && [ ! -L "$HOME/.claude/$f" ]; then
    echo "==> Backing up existing ~/.claude/$f -> $f.bak"
    mv "$HOME/.claude/$f" "$HOME/.claude/$f.bak"
  fi
  [ "$(readlink "$HOME/.claude/$f")" = "$CLAUDE_REPO/$f" ] || ln -sfn "$CLAUDE_REPO/$f" "$HOME/.claude/$f"
done
for d in skills themes; do
  # repo 側に実体が無ければ symlink を張らない（themes/ 未 push の端末で壊れた symlink を作らない）
  [ -d "$CLAUDE_REPO/$d" ] || continue
  if [ -d "$HOME/.claude/$d" ] && [ ! -L "$HOME/.claude/$d" ]; then
    echo "==> Backing up existing ~/.claude/$d -> $d.bak"
    mv "$HOME/.claude/$d" "$HOME/.claude/$d.bak"
  fi
  [ "$(readlink "$HOME/.claude/$d")" = "$CLAUDE_REPO/$d" ] || ln -sfn "$CLAUDE_REPO/$d" "$HOME/.claude/$d"
done
# 安全の床の SSOT 検証: settings.json の生成対象（sandbox denyRead/deniedDomains・
# permissions.deny の Read/WebFetch）が shared/SECRET_PATHS.txt・shared/EXFIL_DOMAINS.txt から
# 再生成した結果と一致するか確認する（乖離＝手編集や取り込み漏れの兆候）。読み取り専用の
# --check で、install.sh 全体は止めない（乖離時は警告して再生成を促す）。
# 前提の可視化: 共有 settings.json は絶対パス（/Users/sho/...）を静的に埋め込むため、
# $HOME が /Users/sho でないマシンでは denyRead/Read deny が実在しないパスを指し、
# その端末の実 ~/.ssh 等が遮断対象から外れる（安全の床が無効化される）。自動で
# per-machine 生成はしない（settings.json を書くと working tree が汚れるため）ので、
# username が異なる環境では警告を出す。
if [ -f "$CLAUDE_REPO/scripts/generate_safety.py" ]; then
  if [ "$HOME" != "/Users/sho" ]; then
    echo "==> 警告: \$HOME=$HOME は /Users/sho ではありません。共有 settings.json の"
    echo "    安全の床（denyRead / permissions.deny の Read パス）は /Users/sho 固定で、"
    echo "    この端末の実際の秘密パスを保護しません。"
    echo "    'python3 $CLAUDE_REPO/scripts/generate_safety.py --home \"\$HOME\"' で再生成が必要です。"
  fi
  if ! python3 "$CLAUDE_REPO/scripts/generate_safety.py" --check; then
    echo "==> 警告: eumesy/ai の安全の床 SSOT と settings.json が乖離しています。"
    echo "    'python3 $CLAUDE_REPO/scripts/generate_safety.py' で再生成し、内容を確認して commit してください。"
  fi
fi

# ---- 8. zsh 設定を symlink ----
for pair in "zsh/zshenv:.zshenv" "zsh/zshrc:.zshrc" "zsh/zprofile:.zprofile"; do
  src="${pair%%:*}"; dst="${pair##*:}"
  if [ -f "$HOME/$dst" ] && [ ! -L "$HOME/$dst" ]; then
    echo "==> Backing up existing ~/$dst -> $dst.bak"
    mv "$HOME/$dst" "$HOME/$dst.bak"
  fi
  ln -sfn "$PWD/$src" "$HOME/$dst"
done

# ---- 9. ~/dotfiles symlink（実体は ghq 配下）----
[ -e "$HOME/dotfiles" ] || ln -s "$PWD" "$HOME/dotfiles"

# ---- 10. Finder Quick Actions（右クリック → New VS Code Tab/Window Here）----
# Services は symlink だと認識されないことがあるため cp で配置
mkdir -p "$HOME/Library/Services"
cp -R macos/*.workflow "$HOME/Library/Services/"
/System/Library/CoreServices/pbs -update 2>/dev/null || true

# ---- 11. Ghostty 設定を symlink ----
mkdir -p "$HOME/.config/ghostty"
if [ -f "$HOME/.config/ghostty/config" ] && [ ! -L "$HOME/.config/ghostty/config" ]; then
  echo "==> Backing up existing ghostty config -> config.bak"
  mv "$HOME/.config/ghostty/config" "$HOME/.config/ghostty/config.bak"
fi
ln -sfn "$PWD/ghostty/config" "$HOME/.config/ghostty/config"

# ---- 12. Dock にアプリを追加（対象は APPS.tsv の dock 列。既にあれば何もしない）----
# app 不在時は dockutil --add の失敗が set -e でスクリプト全体を止めるため、
# 存在を確認してから追加する（無ければ警告してスキップ）
if command -v dockutil >/dev/null 2>&1; then
  dock_apps="$(awk -F'\t' '$3 == "yes" { print $1 }' APPS.tsv)"
  while IFS= read -r label; do
    [ -n "$label" ] || continue
    app=""
    # 後ろ 2 つは macOS 標準アプリ（Screen Sharing など）の場所
    for dir in /Applications /System/Applications /System/Applications/Utilities; do
      if [ -d "$dir/$label.app" ]; then app="$dir/$label.app"; break; fi
    done
    if [ -n "$app" ]; then
      # --find は「最近使ったアプリ」（recent-apps）にも一致するので、固定済み（persistent-apps）かどうかを見る
      dock_found="$(dockutil --find "$app" 2>/dev/null || true)"
      case "$dock_found" in *" was found in persistent-apps "*) ;; *) dockutil --add "$app" ;; esac
    else
      echo "==> $label.app が見つからないため Dock 追加をスキップ（brew bundle 失敗、または APPS.tsv の app 名の誤り?）"
    fi
  done <<< "$dock_apps"
fi

# ---- 13. 自作 VS Code 拡張を symlink（.tex を開くと数式プレビュー自動起動）----
mkdir -p "$HOME/.vscode/extensions"
ln -sfn "$PWD/vscode/extensions/latex-auto-mathpreview" \
        "$HOME/.vscode/extensions/eumesy.latex-auto-mathpreview-0.0.1"

# ---- 14. iTerm2: Dynamic Profile を symlink し、デフォルトプロファイルに設定 ----
# プロファイルの実体は iterm2/profiles.json（見た目は TERMINAL_APPEARANCE.conf から生成）。iTerm2 は
# DynamicProfiles ディレクトリを監視するので、JSON の変更は起動中でも即時反映される。
# ※ defaults write は iTerm2 起動中に実行すると終了時に上書きされうるため、
#    iTerm2 を終了してから実行するのが安全
mkdir -p "$HOME/Library/Application Support/iTerm2/DynamicProfiles"
ln -sfn "$PWD/iterm2/profiles.json" "$HOME/Library/Application Support/iTerm2/DynamicProfiles/profiles.json"
defaults write com.googlecode.iterm2 "Default Bookmark Guid" -string "dotfiles-default-profile"

# ---- 15. 自動同期 LaunchAgent（1 時間ごとに各 repo を pull。対象はスクリプトの CONFIG）----
# 実体は scripts/dotfiles-auto-sync.sh（README「複数 Mac での運用」参照）。
# 登録は legacy な load/unload でなく bootstrap/bootout を使う（bootout → bootstrap で冪等）。
# GUI セッション外（ssh 等）だと bootstrap は失敗しうるので、install.sh 全体は止めず警告に留める
place_launch_agent com.eumesy.dotfiles-auto-sync
launchctl bootout "gui/$(id -u)/com.eumesy.dotfiles-auto-sync" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/com.eumesy.dotfiles-auto-sync.plist" \
  || echo "==> LaunchAgent の登録に失敗（GUI セッション外?）。自動同期は停止したままなので、ログイン後に install.sh を再実行してください"

# ---- 16. cmux 設定を symlink ----
# ターミナル部分の見た目（背景・半透明・ブラー等）は cmux も ~/.config/ghostty/config を
# 読むため Ghostty と共通。ここでは app UI 側の設定（cmux/cmux.json）を管理する。
# 反映は `cmux reload-config`（起動中でも可）
mkdir -p "$HOME/.config/cmux"
if [ -f "$HOME/.config/cmux/cmux.json" ] && [ ! -L "$HOME/.config/cmux/cmux.json" ]; then
  echo "==> Backing up existing cmux.json -> cmux.json.bak"
  mv "$HOME/.config/cmux/cmux.json" "$HOME/.config/cmux/cmux.json.bak"
fi
ln -sfn "$PWD/cmux/cmux.json" "$HOME/.config/cmux/cmux.json"

# ---- 17. Claude.app（デスクトップ版）をダークモードにする ----
# 外観は ~/Library/Application Support/Claude/config.json の "userThemeMode" キー
# （MCP 設定の claude_desktop_config.json とは別ファイル）。この JSON には OAuth トークン等の
# 秘密情報が同居するため、symlink で repo に持ち込めない（トークンが漏れる）。そこで該当キー
# だけを plutil で in-place 書き換えする。plutil は macOS 標準（依存なし）で JSON 形式を保ち、
# 他キー・トークンは保持、何度実行しても結果は同じ（冪等）。config.json はアプリ初回起動時に
# 作られるので、未起動の新規端末ではこのキーだけのファイルを先に置く（他のキーはアプリが足す想定）。
# トークンが入るファイルなので、本人だけが読める権限で作り、存在確認の直後にアプリが作っていた場合は
# 上書きしない（set -C）。
# ※ Claude.app 起動中に書き換えると終了時に上書きされうるため、Claude.app を終了してから
#    実行するのが安全（反映は次回起動時）。
CLAUDE_APP_CONFIG="$HOME/Library/Application Support/Claude/config.json"
if [ -f "$CLAUDE_APP_CONFIG" ]; then
  plutil -replace userThemeMode -string dark "$CLAUDE_APP_CONFIG" \
    || echo "==> Claude.app のダークモード設定に失敗（config.json が不正?）。スキップします"
else
  { mkdir -p "$(dirname "$CLAUDE_APP_CONFIG")" \
      && (umask 077; set -C; printf '{"userThemeMode":"dark"}\n' > "$CLAUDE_APP_CONFIG"); } \
    || echo "==> Claude.app の config.json を作れませんでした。スキップします"
fi

# ---- 18. 自作 CLI（bin/）を ~/.local/bin へ symlink ----
# bin/ 配下は PATH から呼ぶ自作コマンド（例: show-diff = ターミナルに横二列 diff を表示）。
# eumesy/ai の bin/（AI 共通の道具。例: browser-preview）も同じ場所に置く。
# ~/.local/bin は zsh/zshrc の先頭で PATH に通している（ステップ 7 の Claude CLI と同じ場所）
mkdir -p "$HOME/.local/bin"
for f in "$PWD"/bin/* "$CLAUDE_REPO"/bin/*; do
  [ -e "$f" ] || continue  # bin/ が空のとき glob がリテラル bin/* のまま回るのを防ぐ
  name="$(basename "$f")"
  if [ -f "$HOME/.local/bin/$name" ] && [ ! -L "$HOME/.local/bin/$name" ]; then
    echo "==> Backing up existing ~/.local/bin/$name -> $name.bak"
    mv "$HOME/.local/bin/$name" "$HOME/.local/bin/$name.bak"
  fi
  ln -sfn "$f" "$HOME/.local/bin/$name"
done

# ---- 19. ログイン時にアプリを起動する LaunchAgent（対象は APPS.tsv の login 列）----
# LaunchAgent は 1 つだけで、ログインのたびに APPS.tsv を読む。対象の増減に install.sh の再実行は不要。
# アプリ内蔵の Launch at login は、外部から設定する公開手段が無いことが多く（Raycast 等）、System Events
# でのログイン項目追加は Automation の許可ダイアログが要るため、ファイル配置だけで済むこの方式を使う。
# 次回ログイン時に自動で読まれるので bootstrap はしない（RunAtLoad が即発火し、再実行のたびに
# 起動中のアプリの窓が開きうるため）
place_launch_agent com.eumesy.dotfiles-login-apps
# 旧方式（Raycast 専用の LaunchAgent）を撤去する。残っていると二重に起動される
rm -f "$HOME/Library/LaunchAgents/com.eumesy.raycast-at-login.plist"

# ---- 20. Karabiner-Elements 設定を symlink ----
# karabiner.json 単体ではなくディレクトリごと張る。ファイル単体の symlink だと Karabiner が変更を
# 検知できない（公式: https://karabiner-elements.pqrs.org/docs/manual/misc/configuration-file-path/）。
# リンク先が変わったときだけ、新しい場所を監視させるため常駐プロセスを再起動する。ラベルは
# バージョンで変わる（末尾に -v3 が付く等）ので検索する。未起動の新規端末では見つからず、案内だけ出す
KARABINER_DIR="$HOME/.config/karabiner"
if [ ! "$KARABINER_DIR" -ef "$PWD/karabiner" ]; then  # -ef: 実体が同じか（~/dotfiles 経由の実行でも一致する）
  if [ -d "$KARABINER_DIR" ] && [ ! -L "$KARABINER_DIR" ]; then
    karabiner_backup="$KARABINER_DIR.bak"
    # 退避先が既にあると mv はその中へ移動してしまうので、別名にする
    [ ! -e "$karabiner_backup" ] || karabiner_backup="$karabiner_backup.$(date +%Y%m%d%H%M%S)"
    echo "==> Backing up existing ~/.config/karabiner -> $karabiner_backup"
    mv "$KARABINER_DIR" "$karabiner_backup"  # .bak
  fi
  mkdir -p "$HOME/.config"
  ln -sfn "$PWD/karabiner" "$KARABINER_DIR"
  karabiner_label="$(launchctl list | awk '$3 ~ /Karabiner-Console-User-Server/ { print $3; exit }' || true)"
  if [ -n "$karabiner_label" ]; then
    launchctl kickstart -k "gui/$(id -u)/$karabiner_label" \
      || echo "==> Karabiner の再起動に失敗。手動で実行してください: launchctl kickstart -k gui/$(id -u)/$karabiner_label"
  else
    echo "==> Karabiner の常駐プロセスが見つかりません。起動中なら Karabiner-Elements を再起動してください（未起動なら不要）"
  fi
fi

# ---- 21. Codex に Rex の agent integration（skill と hook）を入れ、hook を承認する ----
# Rex の中で起動した Codex に、自分のペインと rex の使い方を伝え、セッション名を付けさせる。
# 置き場所（~/.agents/skills/rex・~/.codex/hooks.json）は repo で管理していないので、端末ごとに生成する。
# setup は再実行しても同じ結果になり、Rex の更新で中身が変わっていれば更新する。
# Claude Code 側は eumesy/ai に commit 済みで、ステップ 7 の symlink で届く（--agent claude を足すと
# symlink 越しに repo を書き換えるので足さない）。承認の仕組みと対象の限定はスクリプトのコメント参照
if command -v rex >/dev/null 2>&1 && command -v codex >/dev/null 2>&1; then
  # 失敗の理由（同名の skill との競合など）は標準出力にも出るので、失敗したときだけ表示する
  if ! rex_setup="$(rex --autostart=false skill setup --agent codex --session-naming 2>&1)"; then
    printf '%s\n' "$rex_setup"
    echo "==> Failed to set up the Rex integration for Codex. Fix the problem above and re-run install.sh"
  elif ! scripts/codex-trust-rex-hook.py; then
    echo "==> Could not approve the Rex hook for Codex. Start codex, run /hooks, and approve the Rex hook there"
  fi
fi

# ---- 22. macOS: Keyboard navigation を ON にする ----
# ダイアログのボタンを Tab / Shift+Tab で移動し、Space で押せるようにする。遠隔操作（Screen Sharing）で
# マウスクリックが効かないときの代替手段。System Settings → Keyboard → Keyboard navigation と同じ設定で、
# Accessibility の Full Keyboard Access とは別物。
# 値は macOS 14 以降の ON である 2 を使う。よく見る 3 は macOS 13 以前の値（nix-darwin の
# system.defaults.NSGlobalDomain.AppleKeyboardUIMode の説明による）
defaults write NSGlobalDomain AppleKeyboardUIMode -int 2

# ---- 23. 作業用のリポジトリを clone ----
# research-env: 汎用ツール（tools/）などの正で、Claude の skill がこの場所を参照する。
# publications・public_html: 業績管理・Web 更新用。publications の bin/pubs は public_html をこの場所（ghq root 配下）で探す。
# 手で編集する作業用の repo なので、ステップ 7 と違い -u を付けない（clone 済みなら何もしない）。
# scripts/dotfiles-auto-sync.sh は、作業中でないとき（未 commit の変更も未 push の commit も無いとき）だけ最新にする。
# 他のステップは依存しないので、失敗しても止めない
for repo in research-env publications public_html; do
  ghq get "github.com/eumesy/$repo" \
    || echo "==> Failed to clone eumesy/$repo. Re-run install.sh to try again"
done

# ---- 24. 論文 PDF のプレビューサーバー（設定ファイルがある Mac だけ）----
# 常時起動する Mac で動かすもの。どの Mac で動かすかは、原稿の一覧（端末ローカルのファイル。原稿の名前が
# 入るので、この公開 repo には置かない）の有無で決める。手順は README「論文執筆の環境」節。
# 動作中なら再起動する（数秒間つながらない）。bootout は非同期で、直後の bootstrap は失敗しうるので一度だけやり直す
if [ -f "$HOME/.config/paper-preview/PROJECTS.json" ]; then
  if "$HOME/ghq/github.com/eumesy/research-env/paper-workflow/preview/setup.sh"; then
    place_launch_agent com.eumesy.paper-preview
    launchctl bootout "gui/$(id -u)/com.eumesy.paper-preview" 2>/dev/null || true
    launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/com.eumesy.paper-preview.plist" 2>/dev/null \
      || { sleep 3; launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/com.eumesy.paper-preview.plist"; } \
      || echo "==> Failed to start the paper preview. Log in to the desktop and re-run install.sh"
  else
    echo "==> Failed to set up the paper preview. Fix the problem above and re-run install.sh"
  fi
else
  # 設定ファイルを消した Mac では止める。元から動かしていない Mac では何も起きない
  launchctl bootout "gui/$(id -u)/com.eumesy.paper-preview" 2>/dev/null || true
  rm -f "$HOME/Library/LaunchAgents/com.eumesy.paper-preview.plist"
fi

# ---- 25. 改名した repo の旧名の symlink を消す ----
# ここまでのステップでリンクがすべて新しい名前になってから行う。残っても害はないので、失敗しても止めない
scripts/repo-renames.sh cleanup || echo "==> Failed to remove the old repo names. Run: ~/dotfiles/scripts/repo-renames.sh cleanup"

echo ""
echo "done."
echo ""
[ -z "$orca_note" ] || printf '%s\n\n' "$orca_note"
# 子プロセスの install.sh からは、呼び出し元やほかのタブのシェルを読み直させられないので、案内だけを出す。
# 自動リロードは、この repo の zshrc を一度読んだシェルでしか働かない。Rex のセッションは、ウィンドウを閉じても
# 古いシェルのまま残る。手動ステップの途中でやめても目に入るよう、その前に出す
echo "Terminals opened before the zsh settings were installed do not have them yet (including Rex sessions)."
echo "If keys like Ctrl-R (fzf) do not work, open a new tab, or run this in each of those terminals:"
echo "  exec zsh -l"
echo ""
# 人の操作が要るステップ（ログイン・権限の許可）を、未完了のものだけ順に案内する。手順は MANUAL_STEPS.tsv。
# 端末以外から実行されたときは一覧の表示だけ。ここで失敗しても、セットアップ本体は終わっているので止めない
echo "残りの手動ステップ:"
scripts/setup-steps.sh || echo "==> 手動ステップの案内に失敗。scripts/setup-steps.sh を実行してください"
echo ""
# 端末でそのままクリックできるよう URL を単独行に出す。#manual-steps は README の該当節に置いた ASCII アンカー
echo "手順の一覧（README）:"
echo "  https://github.com/eumesy/dotfiles#manual-steps"
echo ""
# 使う人だけが行う設定で、iPhone・iPad の分もあるので、手動ステップ（Mac ごとに完了を記録する）には入れず、場所だけを示す
echo "論文を書く環境も整える場合（常時起動の Mac・手元の Mac・iPhone・iPad）:"
echo "  https://github.com/eumesy/dotfiles#paper-workflow"
[ -z "$brew_failed" ] || exit 1  # 案内は EXIT の trap が出す

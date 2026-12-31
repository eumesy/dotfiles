#!/usr/bin/env bash
#
# dotfiles などのリポジトリ（CONFIG の REPOS_DEFAULT）の自動同期スクリプト
#
# 背景:
#   全端末が常時電源オンの複数 Mac 運用では「端末を使い始めるタイミング」が無いため、
#   launchd（macos/com.eumesy.dotfiles-auto-sync.plist、install.sh が配置・登録）から
#   定期実行して、他端末が push した変更を自動で取り込む。
#
# 処理の流れ（リポジトリごと）:
#   1. 同期するブランチ（main。public_html は master）以外にいる（作業中）・detached HEAD の場合は何もしない
#   2. fetch する。失敗（オフライン等）はログに残して静かに終了。
#      fetch はこの実行に限り ssh remote を https に読み替える（launchd 環境には
#      SSH_AUTH_SOCK が無く ssh が使えないため。private の eumesy/ai は gh の credential helper で認証する）
#   3. rebase --autostash で upstream に追いつく（未 commit 差分は autostash が退避・復元）。
#      コンフリクトで失敗したら rebase を中止して macOS 通知を出す。
#      autostash の復元だけがコンフリクトした場合（マーカーが tree に残り、
#      同じ差分が stash にも保持される）も通知する
#   4. 人の確認が要るファイルが更新されていたら macOS 通知を出す:
#      install.sh / Brewfile / REPO_RENAMES.tsv →「install.sh を再実行」、
#      settings.json / skills / CLAUDE.md → 「Claude 設定の更新。内容を確認」
#      （Claude 設定は無人反映される設計なので、事後確認の通知を必ず出す。
#      自分専用の repo だから許容している。共同編集にするなら見直す）
#   dotfiles-private・research-env・publications・public_html は、手で編集する作業用の repo なので扱いを変える（FF_ONLY_REPOS）。未 commit の変更も
#   未 push の commit も無いときだけ早送りし、それ以外はログに残して何もしない。3 と 4 は行わない。
#   代わりに、動かしている PDF プレビューのプログラムが変わったら「install.sh を再実行」を通知する
#
# 使い方:
#   scripts/dotfiles-auto-sync.sh            # CONFIG の既定リポジトリを同期
#   scripts/dotfiles-auto-sync.sh <path>...  # 指定したリポジトリだけ同期（既定を上書き）
#
# 依存: git・osascript（macOS 標準）。launchd から呼ばれる前提だが手動実行も可。

set -u

# launchd の最小環境でも git 等が見つかるよう PATH を明示する
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin"

# ---- CONFIG ----
# 同期対象リポジトリ（コマンドライン引数で上書き可）
REPOS_DEFAULT=(
  "$HOME/ghq/github.com/eumesy/dotfiles"
  "$HOME/ghq/github.com/eumesy/ai"
  "$HOME/ghq/github.com/eumesy/dotfiles-private"
  "$HOME/ghq/github.com/eumesy/research-env"
  "$HOME/ghq/github.com/eumesy/publications"
  "$HOME/ghq/github.com/eumesy/public_html"
)
# 作業中の tree に rebase / autostash を掛けず、早送りだけで取り込むリポジトリ
FF_ONLY_REPOS=(
  "$HOME/ghq/github.com/eumesy/dotfiles-private"
  "$HOME/ghq/github.com/eumesy/research-env"
  "$HOME/ghq/github.com/eumesy/publications"
  "$HOME/ghq/github.com/eumesy/public_html"
)
# 同期するブランチ。clone に記録された origin/HEAD は、既定ブランチが変わっても更新されないので使わない
sync_branch() { # $1: リポジトリのパス
  case "$(basename "$1")" in
    public_html) echo master ;;
    *) echo main ;;
  esac
}
# PDF プレビュー（install.sh のステップ 24）。設定ファイルがある Mac でだけ、プログラムの更新を通知する
PREVIEW_DIR="paper-workflow/preview"
PREVIEW_CONFIG="$HOME/.config/paper-preview/PROJECTS.json"
# これらが更新されたら「install.sh 再実行」を通知する（repo ルートからの相対パス）
STRUCTURAL_FILES=(install.sh Brewfile REPO_RENAMES.tsv)
# これらが更新されたら「Claude 設定の更新。内容を確認」を通知する
CLAUDE_CONFIG_FILES=(settings.json skills CLAUDE.md)
# 多重起動防止ロック（launchd 定期実行と手動実行の競合を防ぐ。テスト用に env で上書き可）
LOCK_DIR="${AUTO_SYNC_LOCK_DIR:-/tmp/com.eumesy.dotfiles-auto-sync.lock}"
# ----------------

log() { echo "[$(date '+%F %T')] $*" >&2; } # launchd 経由では ~/Library/Logs のログに残る

# 多重起動防止。まず取得を試み、失敗時のみ「trap が走らず残った古いロック（6 時間超）」を
# 疑って一度だけ回収を試みる（先に stale 判定すると、生きたロックを消し合うレースの窓が広がる）
if ! mkdir "$LOCK_DIR" 2>/dev/null; then
  [ -n "$(find "$LOCK_DIR" -maxdepth 0 -mmin +360 2>/dev/null)" ] || exit 0
  rmdir "$LOCK_DIR" 2>/dev/null || true
  mkdir "$LOCK_DIR" 2>/dev/null || exit 0
fi
trap 'rmdir "$LOCK_DIR" 2>/dev/null' EXIT

notify() { # $1: 通知本文
  /usr/bin/osascript -e "display notification \"$1\" with title \"dotfiles auto-sync\"" >/dev/null 2>&1 || true
}

on_sync_branch() { # $1: リポジトリの絶対パス
  [ "$(git -C "$1" branch --show-current 2>/dev/null)" = "$(sync_branch "$1")" ]
}

fast_forward() { # $1: リポジトリの絶対パス（fetch 済み）
  local repo="$1" changes before
  # 未追跡のファイルも作業中とみなす（git の設定で隠れないよう明示する）
  if ! changes="$(git -C "$repo" status --porcelain --untracked-files=normal 2>/dev/null)" || [ -n "$changes" ]; then
    log "$repo: 未 commit の変更があるためスキップ"
    return 0
  fi
  # fetch の間にブランチが切り替えられていたら触らない
  on_sync_branch "$repo" || return 0
  before="$(git -C "$repo" rev-parse HEAD)"
  # git の既定では、ignore されたファイルは黙って上書きされる
  if ! git -C "$repo" merge --ff-only --no-overwrite-ignore --quiet '@{u}' >/dev/null 2>&1; then
    log "$repo: 早送りできないためスキップ（未 push の commit?）"
    return 0
  fi
  if [ -f "$PREVIEW_CONFIG" ] && ! git -C "$repo" diff --quiet "$before" HEAD -- "$PREVIEW_DIR" 2>/dev/null; then
    notify "$(basename "$repo"): PDF プレビューの更新を取り込みました。install.sh を再実行してください"
  fi
}

sync_repo() { # $1: リポジトリの絶対パス
  local repo="$1"
  [ -e "$repo/.git" ] || return 0
  # 作業ブランチ中・detached HEAD の作業ツリーには触らない
  on_sync_branch "$repo" || return 0
  # fetch 失敗（オフライン等）はログに残して静かにスキップ
  if ! git -C "$repo" -c url.https://github.com/.insteadOf=git@github.com: fetch --quiet; then
    log "$repo: fetch failed（オフライン?）"
    return 0
  fi
  # upstream 未設定は「更新なし」と区別してログに残す（永久に同期されない誤設定の検知）
  if ! git -C "$repo" rev-parse -q --verify '@{u}' >/dev/null 2>&1; then
    log "$repo: $(sync_branch "$repo") に upstream が未設定のためスキップ"
    return 0
  fi
  # 取り込むものが無ければ終了
  [ "$(git -C "$repo" rev-list --count 'HEAD..@{u}')" -gt 0 ] || return 0

  # 引数の末尾の / や symlink で判定が外れて rebase に進まないよう、文字列でなく実体で比べる
  local ff_only
  for ff_only in "${FF_ONLY_REPOS[@]}"; do
    if [ "$repo" -ef "$ff_only" ]; then
      fast_forward "$repo"
      return 0
    fi
  done

  local before stash_before stash_after
  before="$(git -C "$repo" rev-parse HEAD)"
  stash_before="$(git -C "$repo" rev-parse -q --verify refs/stash 2>/dev/null || echo none)"
  # fetch 済みなので、ネットワークを使わず upstream へ rebase で追いつく
  if ! git -C "$repo" rebase --autostash --quiet '@{u}' >/dev/null 2>&1; then
    git -C "$repo" rebase --abort >/dev/null 2>&1 || true
    log "$repo: rebase failed"
    notify "pull が失敗しました（コンフリクトの可能性）。git -C $repo status を確認してください"
    return 0
  fi
  # rebase 成功後、autostash の復元だけがコンフリクトすることがある。このとき git は
  # working tree にコンフリクトマーカーを残し、同じ差分を stash にも保持する（実機確認済み）
  stash_after="$(git -C "$repo" rev-parse -q --verify refs/stash 2>/dev/null || echo none)"
  if [ "$stash_after" != "$stash_before" ]; then
    notify "未 commit 差分の復元がコンフリクトしています。git -C $repo status で解消し、解消後に git stash drop してください"
  fi
  if ! git -C "$repo" diff --quiet "$before" HEAD -- "${STRUCTURAL_FILES[@]}" 2>/dev/null; then
    notify "$(basename "$repo"): 構成が変わる更新を取り込みました。install.sh を再実行してください"
  fi
  if ! git -C "$repo" diff --quiet "$before" HEAD -- "${CLAUDE_CONFIG_FILES[@]}" 2>/dev/null; then
    notify "$(basename "$repo"): Claude 設定の更新を取り込みました。git -C $repo log で内容を確認してください"
  fi
}

repos=("${REPOS_DEFAULT[@]}")
[ "$#" -gt 0 ] && repos=("$@")
for r in "${repos[@]}"; do
  sync_repo "$r"
done

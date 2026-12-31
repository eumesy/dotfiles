#!/usr/bin/env bash
# install.sh の GitHub 認証後に実行。同期先は dotfiles-auto-sync.sh と揃える。
set -euo pipefail
repo="$HOME/ghq/github.com/eumesy/dotfiles-private"
link="$HOME/.gitconfig.local"
url=https://github.com/eumesy/dotfiles-private.git

if [[ -e "$link" || -L "$link" ]]; then
  if [[ "$(readlink "$link" || true)" != "$repo/gitconfig.local" ]]; then
    echo "既存の $link を保護するため停止しました。内容を確認して移行してください。" >&2
    exit 1
  fi
fi
if [[ ! -d "$repo/.git" ]]; then
  git clone "$url" "$repo"
elif [[ "$(git -C "$repo" remote get-url origin)" != "$url" ]]; then
  echo "$repo の origin が想定と異なります。" >&2
  exit 1
else
  bash "$(dirname "$0")/dotfiles-auto-sync.sh" "$repo"
fi

email="$(git config --file "$repo/gitconfig.local" --get user.email)"
[[ -n "$email" ]]
if [[ ! -L "$link" ]]; then
  ln -s "$repo/gitconfig.local" "$link"
fi
if ! git config --global --no-includes --get-all include.path | grep -Fxq '~/.gitconfig.local'; then
  git config --global --add include.path '~/.gitconfig.local'
fi
# 旧 install.sh が直接書いたアドレスを退避。include 先の設定は変更しない。
if old="$(git config --global --no-includes --get-all user.email)"; then
  backup="$HOME/.gitconfig.email.before-dotfiles-private"
  if [[ ! -e "$backup" ]]; then
    (umask 077; set -C; printf '%s\n' "$old" > "$backup")
  fi
  if [[ "$(cat "$backup")" != "$old" ]]; then
    echo "退避済みの値と異なる user.email があるため移行を停止しました。" >&2
    exit 1
  fi
  git config --global --unset-all user.email
fi
if [[ "$(git config --global --includes --get user.email)" != "$email" ]]; then
  echo "別の Git 設定が user.email を上書きしています。" >&2
  exit 1
fi

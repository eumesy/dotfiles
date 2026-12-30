# CLI tools
brew "git"
brew "gh"
brew "ghq"   # リポジトリを ~/ghq/github.com/<user>/<repo> に統一配置
brew "fzf"   # インクリメンタル検索（ghq のリポジトリ選択などに使用）
brew "dockutil"  # Dock の項目を CLI で管理
brew "zoxide"    # 訪れたディレクトリを frecency で記録・ジャンプ
brew "eza"       # ls の現代的代替（色・git 状態・tree 表示）
brew "bat"       # syntax highlight 付き cat/pager（less のハイライトにも使用: zshrc の LESSOPEN）
brew "starship"  # モダンなプロンプト（空行区切り＋色付き ❯ で入力/出力を見分けやすく。zshrc で init）
brew "node" # npm. PDF プレビュー（install.sh のステップ 24）の部品を入れるのに使う
brew "uv"        # Python のバージョン・仮想環境・パッケージ管理（uvx でツールの一時実行も可）
brew "git-split-diffs" # git diff/show を GitHub 風 side-by-side でハイライト表示（install.sh で core.pager に設定）

# Apps
# Web ブラウザ（Overleaf のコメント書き出し用拡張など）。手で入れた Chrome があると brew での導入が失敗した Mac がある（原因は未特定）ので、
# 既にあれば何もしない。更新は Chrome 自身が行うので、brew の管理下に無くてもよい
cask "google-chrome" unless File.exist?("/Applications/Google Chrome.app")
cask "visual-studio-code"
cask "iterm2"
cask "ghostty"  # ターミナル（GPU 描画・Claude Code の Shift+Enter/通知に無設定で対応）
cask "cmux"     # Ghostty ベースのターミナル。AI エージェント並走用（ワークスペース管理・入力待ち通知・Agent Teams 統合）
cask "rex-app"  # Rex（セッションが残る端末マルチプレクサ。見た目は scripts/rex-appearance.sh で端末共通の preset に合わせる）
cask "stablyai/orca/orca", trusted: true  # Orca（AI エージェントを worktree ごとに並走させるアプリ）。公式 tap。短い名前の "orca" は別物（plotly のツール）。trusted は、公式以外の tap を brew bundle が確認なしで読み込むための指定（この cask だけを信頼する）
cask "claude"   # Claude.app（Claude Code のデスクトップ版もこのアプリ。CLI は自己更新型のため install.sh で導入）
cask "codex"    # OpenAI Codex CLI（cask 配布の CLI。Claude Code から検証用 agent として呼ぶ。導入・認証・秘密情報の扱いは README「OpenAI Codex CLI（検証用 agent）」参照。~/.codex/config.toml を repo 管理にするときは、auth.json と分離されていることを先に確認する）
cask "antigravity-cli"  # Google Antigravity CLI（コマンド名 agy。Gemini をターミナルやスクリプトから呼ぶ agent。Gemini CLI は 2026-06-18 に個人プラン向けの提供を終えたので、後継のこちらを使う）
cask "chatgpt"  # ChatGPT.app（OpenAI 公式デスクトップ版）。auto_updates の GUI cask なので版更新はアプリ自己更新に任せ、brew は宣言・初回 install のみ担う
cask "raycast"  # ランチャー兼ウィンドウ配置（画面分割）
cask "karabiner-elements"  # キーボードカスタマイズ（キー remap）
cask "tailscale-app"  # Tailscale（WireGuard ベースの VPN。自分の端末同士を外出先からもつなぐ）。GUI と CLI を含む
cask "obsidian"  # App に加え CLI（/opt/homebrew/bin/obsidian → app 内 obsidian-cli）も入る。auto_updates なので版更新はアプリ自己更新に任せ、brew は宣言・初回 install のみ担う

# Fonts
cask "font-jetbrains-mono-nerd-font"  # Nerd Font グリフ付き JetBrains Mono（VS Code ターミナルの予備フォント）
cask "font-plemol-jp-nf"  # PlemolJP NF（IBM Plex Mono + IBM Plex Sans JP 合成、半角:全角=1:2、Nerd Font グリフ付き）。ターミナルの日本語表示用（端末共通の preset と VS Code ターミナルで PlemolJP Console NF を使用）

# TeX（TeX Live 本体は scripts/install-texlive.sh が公式の install-tl で導入する。MacTeX の cask は 6.9GB あり遅いので使わない）
brew "ghostscript"  # EPS / PS の変換（TeX Live は macOS 用の gs を含まない）
brew "gnupg"        # TeX Live の署名の検証（install-texlive.sh と tlmgr が使う）

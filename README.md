# dotfiles

Mac のセットアップを 1 コマンドで再現するためのリポジトリ。

## アプリ一覧

`login` = ログイン時に起動、`dock` = Dock に追加、`settings` = repo で管理している設定。編集方法は「アプリごとの設定（APPS.tsv）」節を参照。

<!-- APPS:BEGIN 自動生成: scripts/gen-readme.sh。手で編集しない -->

| app | login | dock | settings | note |
|---|:-:|:-:|---|---|
| Raycast | yes |  |  | ランチャー兼ウィンドウ配置。アプリ内の Launch at login はオフにする（二重起動を防ぐ） |
| Ghostty |  | yes | [`ghostty/config`](ghostty/config) | ターミナル |
| cmux |  |  | [`cmux/cmux.json`](cmux/cmux.json)<br>[`ghostty/config`](ghostty/config) | AI エージェント並走用ターミナル。見た目は Ghostty と共通 |
| iTerm |  |  | [`iterm2/profiles.json`](iterm2/profiles.json) | ターミナル |
| Visual Studio Code |  |  | [`vscode/settings.json`](vscode/settings.json)<br>[`vscode/keybindings.json`](vscode/keybindings.json)<br>[`vscode/extensions`](vscode/extensions) | 普段の同期は Settings Sync が主 |
| Claude |  |  | [`install.sh`](install.sh) | ダークモードのみ設定（設定ファイルに秘密情報が同居するため repo に置かない） |
| Karabiner-Elements |  | yes | [`karabiner`](karabiner) | キー remap（Emacs 風キーバインド、左右 Command 単体で英数 / かな など） |
| Tailscale | yes |  |  | 自分の端末同士をつなぐ VPN。アプリ内の Start on Login はオフにする（二重起動を防ぐ） |
| ChatGPT |  |  |  |  |
| Obsidian |  |  |  |  |
| Screen Sharing |  | yes |  | macOS 標準の画面共有 |

<!-- APPS:END -->

## 新しい Mac での手順

```sh
xcode-select --install
git clone https://github.com/eumesy/dotfiles.git ~/ghq/github.com/eumesy/dotfiles
~/ghq/github.com/eumesy/dotfiles/install.sh   # ~/dotfiles symlink も作られる
```

初回の install.sh は、Homebrew 経由の MacTeX（TeX Live 一式）のダウンロードとインストールが重いため時間がかかる。その後 GitHub へのログインで一度止まるので、端末で Enter を押してブラウザを開き、ワンタイムコード（クリップボードにコピー済み）を貼り付けて承認する（手順は端末にも表示される）。private repo の eumesy/claude を clone するために必要で、username / password の手入力は要らない。

インストールされるもの:

- Homebrew と [`Brewfile`](Brewfile) に列挙したパッケージ
  （CLI ツール・GUI アプリ・MacTeX。各ツールの役割は Brewfile 内のコメント参照）
- VS Code 拡張（リストは [`install.sh`](install.sh) 内。普段は Settings Sync が
  拡張も同期するが、未ログインでも最低限動くように install.sh でも入れる）
- 各種設定ファイルの symlink（対象の一覧は [`install.sh`](install.sh) 参照）

install.sh は冪等（何度実行しても安全）に保つ規約で、非冪等になりがちな書き方は
[`scripts/lint-install.sh`](scripts/lint-install.sh) が検出する（pre-commit hook で自動実行）。

<!-- install.sh の完了メッセージがこのアンカーにリンクしている -->
<a name="manual-steps"></a>

### install.sh 完了後の手動ステップ

install.sh は最後に、まだ済んでいないものだけを順に案内する。ログインコマンドやアプリは自動で開くので、人が行うのはブラウザでの承認や設定、権限の許可だけ。後回しにした分は、次のコマンドで続きから再開できる（`--status` を付けると完了状況だけを表示する）。Karabiner-Elements と Raycast の権限は自動で確認できないので、許可し忘れていても完了と表示される。

```sh
~/dotfiles/scripts/setup-steps.sh
```

端末ごとに一度だけ（Tailscale の MagicDNS と HTTPS Certificates は最初の 1 台でだけ）必要な手順は次のとおり（[`MANUAL_STEPS.tsv`](MANUAL_STEPS.tsv) から生成。直すときは TSV を編集して [`scripts/gen-readme.sh`](scripts/gen-readme.sh) を実行する）。

<!-- MANUAL_STEPS:BEGIN 自動生成: scripts/gen-readme.sh。手で編集しない -->

1. **Claude Code にログイン**: ブラウザが開くので、Claude のアカウントで承認する。手動なら `claude auth login`
2. **Codex にログイン**: ブラウザが開くので、ChatGPT のアカウント（有料プラン）で承認する。手動なら `codex login`
3. **VS Code で Settings Sync を有効にする**: VS Code で `Cmd+Shift+P` →「Settings Sync: Turn On」→ Sign in を押し、GitHub アカウントでログインする。手元とクラウドの設定のどちらを使うか聞かれたら、クラウド側（Replace Local）を選ぶ
4. **Karabiner-Elements を許可する**: アプリの案内に従い、System Settings でドライバ（システム機能拡張）を承認する。続けて Privacy & Security → System & App Protection Override（macOS 26 以前は Accessibility）で Karabiner-Core-Service をオンにする。一覧に無ければ `+` → `Cmd+Shift+G` で `/Applications/Karabiner-Elements.app/Contents/Helpers/Karabiner-Core-Service.app` を追加する。キーボードの種類を聞かれたら、物理 US 配列なら ANSI を選ぶ
5. **Raycast の初期設定**: アプリの案内に従って最後まで進め、System Settings の Privacy & Security → System & App Protection Override（macOS 26 以前は Accessibility）で Raycast をオンにする（ウィンドウ配置に必要）。Launch at login はオフにする（自動起動は repo 側で設定済み）
6. **Tailscale にログイン**: アプリの案内に従い、System Settings の General → Login Items & Extensions → Network Extensions の ⓘ で Tailscale Network Extension をオンにし、Touch ID かパスワードで認証して Done を押す（macOS 14 以前は Privacy & Security で Allow を押して認証する）。VPN 構成の追加を求められたら Allow を押す。続けてメニューバーの Tailscale アイコンからログインし、ブラウザで承認する（他の端末と同じアカウントを使う）。最後にアプリの設定で Start on Login をオフにする（自動起動は repo 側で設定済み）
7. **tailscale コマンドを端末で使えるようにする**: Tailscale アプリの Settings → CLI integration を開き、画面の案内に従って追加する（管理者の認証を求められたら承認する）
8. **Tailscale の MagicDNS と HTTPS Certificates を有効にする**: Tailscale を接続した状態で行う（切断中は、有効にしても完了と判定されない）。ブラウザで開く管理画面の DNS ページ（<https://console.tailscale.com/admin/dns>）で、MagicDNS を Enable にし（有効ならそのまま）、続けて HTTPS Certificates の Enable HTTPS を押して、端末名と tailnet の DNS 名が公開台帳に載ることの確認に同意する。知られたくない端末名があれば、その前に Machines ページ（<https://console.tailscale.com/admin/machines>）の端末のメニュー → Edit machine name で改名する。tailnet 全体の設定なので、1 台で済ませれば他の端末では不要

<!-- MANUAL_STEPS:END -->

必要になったときだけ行うもの:

- **Overleaf のプロジェクトを手元に置く**: `git clone https://git.overleaf.com/<projectId>`（URL は Overleaf の Menu → Git に表示される）。ユーザー名は `git`、パスワードは Overleaf の Account Settings → Git integration tokens で発行したトークン。一度入力すれば Keychain に保存される。
- **Mac 2 台を有線で直結して画面共有を使う**: [`macos/ethernet-direct.md`](macos/ethernet-direct.md) の手順で設定する。

## 複数 Mac での運用（変更の同期）

セットアップ後の日常運用。同期チャネルは 3 系統: この repo、[eumesy/claude](https://github.com/eumesy/claude)（Claude Code 設定）、VS Code Settings Sync（後述「VS Code 設定の管理方針」）。

### 変更した端末側

- commit したら**その場で push** する。未 push のまま放置すると、他端末での変更とのコンフリクトの温床になる。
- 設定ファイルの実体は repo 内にあり各所から symlink で参照されているので、アプリの設定画面や手編集で設定を変えた場合も差分は repo の working tree に現れる。`git status` で気づいたら commit & push する。

### 他の端末側（変更を受け取る）

受け取りは自動。LaunchAgent（[`macos/com.eumesy.dotfiles-auto-sync.plist`](macos/com.eumesy.dotfiles-auto-sync.plist)、install.sh が配置・登録）が 1 時間ごとに [`scripts/dotfiles-auto-sync.sh`](scripts/dotfiles-auto-sync.sh) を実行し、この repo と eumesy/claude を pull する。全端末が常時電源オンでも人の操作なしで同期される。

- 設定ファイルの**内容**の変更（zshrc の中身など）は symlink 経由なので pull だけで反映される。Settings Sync などが書き込んだ未 commit の差分は autostash が退避・復元する。
- **Claude 設定（eumesy/claude）は無人で全端末に反映される**設計（自分専用 repo であることを前提に許容）。その代わり、反映されたことは下記の通知で必ず知らせる。
- 人の対応・確認が要る事象だけ macOS 通知が出る:
  - **構成**が変わる更新（install.sh / Brewfile の変更）を取り込んだとき → install.sh を再実行する（冪等。TeX は更新があるときだけ更新する。sudo パスワードを求められるのは、初回、TeX の年次版が変わったとき、`sudo tlmgr` を使った後だけ）。
  - Claude 設定（settings.json / skills / CLAUDE.md）の更新を取り込んだとき → `git log` で内容を確認する。
  - pull がコンフリクトしたとき → 手動で解消する。`vscode/` 配下は Settings Sync が同期した側（新しい方）を正として解消し、commit し直す。それ以外は通常どおり内容を見て解消する。
- main にいる端末だけ pull する（作業ブランチ・detached HEAD の端末では何もしない）。fetch できない（オフライン等）ときは何もせず、記録は `~/Library/Logs/com.eumesy.dotfiles-auto-sync.log` に残る。
- 次の実行を待たずに今すぐ反映したいときは手動で:

  ```sh
  git -C ~/dotfiles pull --rebase --autostash && ~/dotfiles/install.sh
  ```

  （eumesy/claude は install.sh 内の `ghq get -u` が pull を兼ねる。`--autostash` は未 commit 差分があると素の pull --rebase が失敗するため）

## アプリごとの設定（APPS.tsv）

[`APPS.tsv`](APPS.tsv) は冒頭「アプリ一覧」の表の生成元で、編集したら [`scripts/gen-readme.sh`](scripts/gen-readme.sh) で表を再生成する（忘れると pre-commit hook が止める）。`login` 列と `dock` 列は実際の設定元でもある。値は `yes` か `-`。`settings` 列は repo 内の設定ファイルの場所を示すだけで、symlink の作成などは [`install.sh`](install.sh) が行う。

- **ログイン時に起動するアプリの増減**: `login` 列を変えるだけでよく、次回ログインから効く。1 つの LaunchAgent が [`scripts/dotfiles-login-apps.sh`](scripts/dotfiles-login-apps.sh) でまとめて開くため、システム設定のログイン項目には `dotfiles-login-apps.sh` が 1 件だけ出る。アプリ側の Launch at login はオフにする（二重起動を防ぐ）。
- **Dock への追加**: `dock` 列を `yes` にして各端末で install.sh を再実行する（この変更だけでは再実行の通知は出ない）。`-` に戻しても Dock からは消えないので、手で外す。
- **アプリの追加**: インストールは [`Brewfile`](Brewfile)、それ以外は APPS.tsv に 1 行足す。`app` 列は `/Applications` 内の名前（`.app` を除く）と一致させる。macOS 標準アプリ（`/System/Applications` とその `Utilities` 内）は `dock` 列だけに対応し、`login` 列には使えない。

## VS Code 設定の管理方針

- **主**: VS Code 内蔵の **Settings Sync**（GitHub アカウントでログイン）が
  設定・拡張・キーバインドを全端末に自動同期する
- **従**: settings.json / keybindings.json の実体は `vscode/` 以下にあり、
  VS Code の設定ディレクトリからは symlink（install.sh が作成）。
  設定変更は自動的に git 管理下に入るので、手動コピーは不要

### 拡張機能の依存・競合メモ

- **PDF 表示は LaTeX Workshop に一本化**（ビルド後のプレビュー・サイドバーからの
  PDF 表示・SyncTeX ジャンプすべて）。**vscode-pdf (tomoki1207.pdf) は入れない**こと。
  LaTeX Workshop と競合して警告が出る（2026-07 に一度入れて削除した実績あり）
- 自作拡張 `latex-auto-mathpreview`（`vscode/extensions/`）は **LaTeX Workshop 依存**
  （そのコマンド `latex-workshop.showMathPreviewPanel` を呼ぶだけの薄いラッパー）。
  LaTeX Workshop が無い環境では何もしない（エラーにもならない）

## Karabiner-Elements 設定

- **権限は、システム設定 → Privacy & Security → System & App Protection Override（システムとアプリの保護の上書き）で Karabiner-Core-Service を許可する。** macOS 27.0〜27.2 では Device Control and Data Access、26 以前では Accessibility という名称だった。27.3 以降の Accessibility は支援技術アプリ専用の別の一覧なので使わない。一覧に Karabiner-Core-Service が無ければ、`+` から `/Applications/Karabiner-Elements.app/Contents/Helpers/Karabiner-Core-Service.app` を追加する（ファイル選択画面で Cmd+Shift+G を押すとパスを入力できる）。
- **キーボードの種類は、物理 US 配列のキーボードなら ANSI を選ぶ**（初回起動時の「Please select the keyboard type you'd like to use」、または設定の Virtual Keyboard）。決めるのは物理キーの配列であって、入力ソースではない。日本語をかな漢字変換で打つ場合も、英文と頻繁に切り替える場合も ANSI のままでよい。JIS を選ぶと `@` や `[` などの記号が刻印とずれる。この選択も `karabiner.json` に保存され、全 Mac で共有される（現在は ANSI）。
- `~/.config/karabiner` は [`karabiner/`](karabiner/) への symlink（install.sh が作成）。ファイル単体ではなくディレクトリごと張るのは、`karabiner.json` 単体の symlink だと Karabiner が変更を検知できないため。
- Karabiner の設定画面での変更は repo の差分として現れるので、commit & push する。Karabiner が自動で作るバックアップ（`automatic_backups/`）は git 管理しない。

## Claude Code グローバル設定

CLI と設定は install.sh が導入する。設定の実体は別リポジトリ [eumesy/claude](https://github.com/eumesy/claude) にあり、`~/.claude/` から symlink で参照している。

端末ごとのログインは「[install.sh 完了後の手動ステップ](#manual-steps)」で行う。資格情報は端末内に保存され、他の端末には同期されない（repo にも入れない）。Claude.app は install.sh がダークモードにする。ならないときは、アプリを終了して install.sh を再実行するか、アプリの Settings → Appearance → Dark を選ぶ。

### 設定を変えたいとき

- **設定・スキル全般**: `~/ghq/github.com/eumesy/claude` のファイルを編集して commit & push する。他の端末には自動で届く（「複数 Mac での運用（変更の同期）」節を参照）。
- **自分の発言の背景色**: eumesy/claude の `themes/highlight-you.json` にある `overrides.userMessageBackground` を、文字が読める濃い色（`#33260f` のような 16 進表記）に変える。反映されなければ、`/theme` で「Highlight your messages (amber)」を選び直すか Claude Code を再起動する。`settings.json` の `tui` が `fullscreen` のときだけ表示される。
- **Claude に読ませないファイル・接続させないドメイン**: eumesy/claude の `shared/SECRET_PATHS.txt` / `shared/EXFIL_DOMAINS.txt` を編集し、同 repo で `python3 scripts/generate_safety.py` を実行し、`git diff` で確認して commit & push する。`settings.json` の該当箇所は自動生成で、直接足したルールは再生成で消える。install.sh が安全の床について警告したときは、直接足したルールがあれば先に 2 つのテキストへ移し、表示されたコマンドを実行する。仕組みと方針は [`shared/SAFETY.md`](https://github.com/eumesy/claude/blob/main/shared/SAFETY.md) にある。

## OpenAI Codex CLI（検証用 agent）

Claude Code が生成した成果物のレビューを別プロバイダのモデルに検証させる（cross-provider review）ための CLI。呼び出し方の規約は Claude skill [`skills/agent-review/`（eumesy/claude リポジトリ内）](https://github.com/eumesy/claude/blob/main/skills/agent-review/SKILL.md) が正。

- **導入**: [`Brewfile`](Brewfile) の `cask "codex"`（Claude Code CLI と違い自己更新型ではないので brew で更新する）
- **認証**: 各マシンで初回に `codex login` を実行し、ブラウザで ChatGPT アカウント（有料プラン。本人は Plus を契約）にログインする。資格情報は `~/.codex/auth.json` に保存される
- **秘密情報の扱い**: `~/.codex/auth.json` はパスワード同等の秘密情報。**この repo にも eumesy/claude にも絶対に入れない**（symlink 管理の対象外）。マシン新調時は `codex login` をやり直すのが正規手順。API キー認証は使わない方針（ChatGPT プランで足りる）。将来 API キーが必要になった場合も、git 管理外のファイルか macOS Keychain に置き、repo には置かない
- **設定**: `~/.codex/config.toml` は現状既定のまま（repo 管理なし）。恒久設定を持ちたくなったら、auth.json と分離されていることを確認したうえで dotfiles 管理に載せる

## Finder の右クリックメニュー

Finder でフォルダを右クリックすると、以下のアクションで直接開ける:

- **New VS Code Window Here** — このリポジトリ同梱の Quick Action
  （`macos/*.workflow`、install.sh が ~/Library/Services に配置）
- **New iTerm2 Tab/Window Here** — iTerm2 が同梱する Service（iTerm2 を入れると自動で出る）
- **New Terminal at Folder / New Terminal Tab at Folder** — macOS 標準

出ない場合: System Settings → Keyboard → Keyboard Shortcuts → Services →
Files and Folders で該当項目を有効化する。

## zsh / シェル設定

主に編集するのは次の 2 つ。install.sh が、Homebrew の PATH を通す [`zsh/zprofile`](zsh/zprofile) とあわせてホームディレクトリに symlink する。使えるキー操作やエイリアスは zshrc のコメントに書いてある。

- [`zsh/zshrc`](zsh/zshrc): 普段の操作に関する設定（キー操作、エイリアス、補完、プロンプトなど）と PATH
- [`zsh/zshenv`](zsh/zshenv): 表示言語など、スクリプトも含むすべての zsh に効かせる環境変数

### 知っておくと便利なこと

- **変更の反映**: zshrc を編集したら、開いている端末で Enter を押すと読み込まれる。エイリアスなどを削除したときは `reload` を実行する。環境変数（`export`）の削除と zshenv の変更は、新しいタブを開くと反映される。起動中の Claude Code には次のセッションから効く。
- **リポジトリへの移動**: 端末で新しく `ghq get` したリポジトリは、すぐに `Ctrl-L` の候補に出る。スクリプトや Claude Code が取得したものは出ないので、`~/dotfiles/scripts/seed-zoxide.sh` でまとめて登録する（過去に `cd` した場所も登録される）。
- **コマンドのメッセージは英語**: 1 回だけ変えたいときは `LANGUAGE=ja_JP wget ...` のように前に付ける（日本語訳を持つコマンドだけに効く）。

## git

git の設定は install.sh が行うので、手で設定するものはない。

### GitHub へのログイン

端末ごとに一度だけ必要。install.sh が途中でログインを求めるので、通常はそこで済む。ログイン済みかどうかは `gh auth status` で確認できる。

ログインし直すとき:

1. `gh auth login --hostname github.com --git-protocol https --web --clipboard` を実行する。
2. 端末にワンタイムコードが表示され、クリップボードにもコピーされる。Enter を押すとブラウザが開く（開かなければ <https://github.com/login/device> を開く）。
3. コードを貼り付け、Continue → Authorize の順に押す。

### diff の表示

`git diff` / `git show` / `git log -p` は、端末内で左右 2 列・色付きで表示される（[git-split-diffs](https://github.com/banga/git-split-diffs)）。

- 長い差分はスクロールして読み、`q` で閉じる。
- 通常の表示で見たいとき: `git --no-pager diff`
- 配色を変えたいとき: `git config --global split-diffs.theme-name github-dark-dimmed`（既定は `dark`。ほかに `arctic` など）

設定の理由（push だけ HTTPS にしている理由など）は [`install.sh`](install.sh) の「6. git」のコメントにある。

## 自作 CLI（bin/）

`bin/` 配下は PATH から呼ぶ自作コマンド。install.sh の「18. 自作 CLI」が `~/.local/bin`（zsh/zshrc の先頭で PATH に通している）へ symlink するので、インストール後はコマンド名だけで呼べる。

### show-diff — ターミナルに色付き横二列 diff を表示する

diff を渡すと、いま使っている端末の中に左右 2 列・色付きで表示する。Ghostty（1.3 以降）と cmux で使える。それ以外の端末（iTerm2、VS Code など）ではエラーになる。

```sh
git diff | show-diff                                      # 作業ツリーの diff を下ペインに
git show HEAD | show-diff --title "課題名 — HEAD の diff"  # タイトル付き（タブ一覧で識別できる）
git diff main...topic | show-diff --tab                   # 大きい diff は新規タブで（Ghostty のみ）
```

Ghostty での操作:

- スクロール: `j` / `k` / スペース
- 検索: `/<パターン>`
- 閉じる: `q`（ペインやタブごと閉じる）

オプション（`--title` 以外は Ghostty 専用）:

- `--title <text>`: タイトルを付ける。
- `--tab`: 下ペインではなく新しいタブで開く。
- `--direction down|right|up|left`: ペインを開く方向（既定は `down`）。
- `--match <substr>`: タイトルに `<substr>` を含むタブを分割して開く。省略時や見つからないときは、いま操作しているタブに開く。`--tab` とは併用できない。

`could not drive Ghostty via AppleScript` と出たら、Ghostty のウィンドウを開いてからやり直す。開いているのに出る場合は、Ghostty が 1.3 以降かを確認する。仕組みと制約は [`bin/show-diff`](bin/show-diff) の冒頭コメントにある。

## LaTeX 執筆環境

執筆は VS Code + LaTeX Workshop で、Overleaf 同等の操作感になるよう設定してある。

- **ビルド**: 各プロジェクトの `latexmkrc` に一元化（例: ISCIE 原稿は platex → dvipdfmx、SyncTeX 有効）。ローカル（MacTeX、brew cask `mactex-no-gui`）と Overleaf で同一のビルドになる
- **TeX Live の所有者と更新**: install.sh は `sudo chown -R <自分> /usr/local/texlive/<年> /usr/local/texlive/texmf-local` を実行し、TeX Live を root ではなく自分の所有にする（自分の所有でないファイルがあるときだけ。パスワードを求められるのはこのため）。以後の更新やパッケージ追加は sudo なしの `tlmgr` で行う。`sudo tlmgr` を使うと root 所有のファイルが混ざり、次の install.sh でまたパスワードを求められる。自分の権限で動くプログラムが TeX の実行ファイルを書き換えられる状態になるので、`tlmgr` に限らず TeX のコマンドは sudo で実行しない（1 人で使う Mac が前提）
- **エディタ操作**: `⌘S` / `C-x C-s` = 保存で自動ビルド、`⌘Enter` / `Ctrl+.` = 手動ビルド（完了後 PDF がカーソル行へ自動スクロール）、PDF 上のダブルクリック = ソースの該当行へジャンプ、`⌥;` = 行コメントのトグル、.tex はソフトラップ表示
- **PDF 表示**: LaTeX Workshop のタブ内ビューアに一本化（前述の「拡張機能の依存・競合メモ」参照）
- **数式プレビュー**: 数式にマウスホバーでポップアップ表示（LaTeX Workshop 標準）。さらに自作拡張 `latex-auto-mathpreview`（`vscode/extensions/`）が、.tex を開いたとき Math Preview Panel を自動で開いて **.tex エディタの直下**に配置し（右列の PDF を侵食しない）、フォーカスをエディタに戻す。カーソルが数式内にある間、パネルにライブレンダリングされる。プレビューは MathJax レンダリングのため実 TeX と差異があり、`vscode/latex-preview-macros.tex` にプレビュー専用の吸収マクロを定義してある（settings.json の `latex-workshop.hover.preview.newcommand.newcommandFile` が参照。実ビルドには無関係）: (1) MathJax が知らないコマンド（`\mathds`, `\textsc` 等）の見た目代替、(2) 負スペース（`\!` 等）・lap 系（`\mathclap` 等）の無効化 — 行頭・行末にあると MathJax の SVG が数式の端をクリップして見切れるため。副作用としてプレビューの字間は実 PDF よりやや広めになる。マクロファイルは保存すれば次のレンダリングから反映（Reload Window 不要）。newcommandFile の絶対パスはマシン依存（`/Users/sho` 前提。存在しないマシンでは黙って無効になるだけでエラーにはならない）。mathtools 系（`\coloneqq` 等）は同 `hover.preview.mathjax.extensions` で対応。プレビューは MathJax レンダリングのため、MathJax が知らないパッケージ由来コマンド（`\mathds`, `\textsc` 等）の見た目代替を `vscode/latex-preview-macros.tex` に定義してある（settings.json の `latex-workshop.hover.preview.newcommand.newcommandFile` が参照。実ビルドには無関係）。mathtools 系（`\coloneqq` 等）は同 `hover.preview.mathjax.extensions` で対応
- **Overleaf 同期**: git bridge で同期（`git clone https://git.overleaf.com/<projectId>`）。co-author が Overleaf 上でコメント・添削している間は push を凍結する（コメントは git で運ばれず、push で位置ずれ・消失しうるため）
- **バージョン管理**: 1 指示 1 commit。GitHub ミラー remote へは commit ごと自動 push、Overleaf への push のみ都度確認。規約の実体は Claude skill [`skills/latex-git-workflow/`（eumesy/claude リポジトリ内）](https://github.com/eumesy/claude/blob/main/skills/latex-git-workflow/SKILL.md)

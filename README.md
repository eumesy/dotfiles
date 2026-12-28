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

ログイン資格情報は端末ローカルに保存され、この repo では同期されないため、各端末で初回に一度だけ次を実施する。手順の実体は [`MANUAL_STEPS.tsv`](MANUAL_STEPS.tsv)（SSOT）で、下記リストと install.sh の完了メッセージはどちらもそこから生成しているため二重管理にならない（下記は手で編集せず、TSV を直して [`scripts/gen-readme.sh`](scripts/gen-readme.sh) で再生成する。pre-commit hook が同期を検査する）。

<!-- MANUAL_STEPS:BEGIN 自動生成: scripts/gen-readme.sh。手で編集しない -->

1. VS Code で Settings Sync にログイン（詳細: 本 README「VS Code 設定の管理方針」節）
2. claude を起動してログイン（詳細: 本 README「Claude Code グローバル設定」節）
3. codex login（詳細: 本 README「OpenAI Codex CLI（検証用 agent）」節）
4. Overleaf を clone: git clone https://git.overleaf.com/<projectId>（詳細: 本 README「LaTeX 執筆環境」節）
5. Claude.app 未起動ならダークモード未適用: 起動後に install.sh 再実行、または Settings → Appearance → Dark（詳細: 本 README「Claude Code グローバル設定」節）
6. Karabiner-Elements を初回起動し、ドライバ（システム機能拡張）の承認と Input Monitoring の許可を行う。キーボードの種類を聞かれたら、物理 US 配列なら ANSI を選ぶ（詳細: 本 README「Karabiner-Elements 設定」節）
7. Raycast を初回起動し、初期設定とアクセシビリティの許可（ウィンドウ配置に必要）を行う。Launch at login はオフにする（自動起動は APPS.tsv の login 列が担う）
8. 任意・Mac 2 台を有線で直結して画面共有を使う場合のみ: macos/ethernet-direct.md の手順で設定

<!-- MANUAL_STEPS:END -->

各ステップの背景・詳細は本 README の該当節（VS Code / Claude Code / Codex / LaTeX 等）を参照。Mac 2 台の有線直結（任意）の手順は [`macos/ethernet-direct.md`](macos/ethernet-direct.md) にある。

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
  - **構成**が変わる更新（install.sh / Brewfile の変更）を取り込んだとき → install.sh を再実行する（冪等。TeX 環境がある端末では tlmgr の更新に sudo パスワードと時間を要する）。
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

- **キーボードの種類は、物理 US 配列のキーボードなら ANSI を選ぶ**（初回起動時の「Please select the keyboard type you'd like to use」、または設定の Virtual Keyboard）。決めるのは物理キーの配列であって、入力ソースではない。日本語をかな漢字変換で打つ場合も、英文と頻繁に切り替える場合も ANSI のままでよい。JIS を選ぶと `@` や `[` などの記号が刻印とずれる。この選択も `karabiner.json` に保存され、全 Mac で共有される（現在は ANSI）。
- `~/.config/karabiner` は [`karabiner/`](karabiner/) への symlink（install.sh が作成）。ファイル単体ではなくディレクトリごと張るのは、`karabiner.json` 単体の symlink だと Karabiner が変更を検知できないため。
- Karabiner の設定画面での変更は repo の差分として現れるので、commit & push する。Karabiner が自動で作るバックアップ（`automatic_backups/`）は git 管理しない。

## Claude Code グローバル設定

- CLI は自己更新型のため brew 管理外とし、install.sh が公式 native installer で導入する（デスクトップ版 Claude.app は通常どおり [`Brewfile`](Brewfile) の cask）
- **Claude.app（デスクトップ版）の外観**: ダークモードに固定する。設定の実体は `~/Library/Application Support/Claude/config.json` の `userThemeMode` キーだが、この JSON には OAuth トークンが同居するため symlink 管理はしない（repo に秘密が漏れる）。install.sh が該当キーだけを `plutil` で in-place に `dark` へ書き換える（macOS 標準・冪等・他キーは保持）。config.json はアプリ初回起動時に作られるため、未起動の新規端末ではスキップされる（起動後に install.sh を再実行するか、アプリの Settings → Appearance → Dark で設定）
- **認証**: 各マシンで初回に `claude` を起動しブラウザでログインする。資格情報は macOS Keychain に保存され、repo では同期されない（Codex 同様、資格情報はこの repo にも eumesy/claude にも入れない）
- 実体は別リポジトリ [eumesy/claude](https://github.com/eumesy/claude)（CLAUDE.md・settings.json・skills/・themes/）。install.sh が `ghq get` で `~/ghq/github.com/eumesy/claude` に clone し、`~/.claude/` 配下から symlink を張る
- 他端末や GitHub Web での編集を取り込む手順は前述「複数 Mac での運用（変更の同期）」参照（pull すれば symlink 経由で反映される）
- **安全の床の SSOT と生成器**: 秘密パス（`~/.ssh` 等）と exfil 遮断ドメインは eumesy/claude の `shared/SECRET_PATHS.txt`・`shared/EXFIL_DOMAINS.txt` を唯一の情報源とし、`scripts/generate_safety.py` が `settings.json` の該当箇所（sandbox の denyRead/deniedDomains・permissions.deny の Read/WebFetch ルール）と Codex 用断片を生成する。値の追加・変更はこの 2 テキストだけを編集して `python3 scripts/generate_safety.py` で再生成する（settings.json 側は手編集しない）。方針・脅威モデルは同 repo の `shared/SAFETY.md`
- install.sh は eumesy/claude が clone 済みなら `generate_safety.py --check` を実行し、settings.json が SSOT と乖離していれば警告する（install 自体は止めない）
- **カスタムテーマ**: `themes/highlight-you.json` は自分の依頼（ユーザーメッセージ）の背景を濃いアンバー（琥珀）で塗って、長いアシスタント応答の中で自分の発言を遡って見つけやすくするテーマ。`settings.json` の `theme` を `custom:highlight-you` にするか、CLI で `/theme` から選ぶと有効になる（`~/.claude/themes/` はファイル保存でホットリロードされる想定。symlink 経由で反映されないときは `/theme` で選び直すか Claude Code を再起動する）。背景色を変えたいときは同ファイルの `overrides.userMessageBackground`（16 進カラー）1 箇所だけ直す。この背景塗りは `tui: "fullscreen"` 時のみ有効（背景トークンは全画面レンダラー専用）。文字色は全体の `text`（既定は明色）を使うため、背景は文字が読める濃色にする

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

`zsh/zshrc`（実体は install.sh が `~/.zshrc` へ symlink）は、先頭で PATH を通した直後に `[[ -o interactive ]] || return 0` を置き、**対話 shell 以外では以降を読み込まない**。エイリアス（`ls`=eza など）・fzf/zoxide・補完・`chpwd` 自動 ls といった対話用の設定は、スクリプトや Claude Code 等のエージェントが打つ非対話 shell には不要で、むしろ有害（eza は BSD `ls` の drop-in ではなくソート・フラグ差でコマンドが期待どおり動かず手戻りになる）なため。

`zsh/zshenv`（実体は install.sh が `~/.zshenv` へ symlink）は、対話・非対話・スクリプトを問わず**全 zsh 起動で最初に読まれる**。ロケール（`LANG`／`LANGUAGE`）のように全 shell で一貫させたい基盤の環境変数だけを置く。CLI のメッセージ言語は英語に固定（`LANGUAGE=en_US:en`）しており、GUI アプリの言語順（macOS の `AppleLanguages=en-JP,ja-JP` = 英語優先）と方向を揃えている。`LANGUAGE` を参照するのは gettext 対応ツール（wget・gpg 等）だけで、macOS 標準の BSD 系ツールは無視する。

- **なぜ ja を入れないか:** 英語は原文で翻訳カタログ(.mo)を持たないため、`LANGUAGE` に `ja_JP` を混ぜると gettext がカタログのない `en` を飛ばして「カタログのある `ja`」に落ち、ja 訳を同梱するツール（wget・gpg 等）が日本語表示になる（実測: `LANGUAGE=en_US:ja_JP` で `wget` が「URLがありません」）。英語優先を保つには `en` で止める。`LANG`/`LANGUAGE` は `:-` 既定で書き、`LANG=C cmd` のような明示指定は尊重する。

- **編集時の約束:** スクリプト・非対話 shell にも必要な `export`（PATH 等）は必ずガード行より**上**に置く。ガードより下に書くと非対話 shell には反映されない。
- **反映タイミング:** Claude Code は起動時に `~/.zshrc` を非対話 source して alias/関数をスナップショット（`~/.claude/shell-snapshots/`）に焼き、各コマンド shell はそれを読む。zshrc を変えても効くのは次のセッション（スナップショット再生成後）から。即時反映したいときは当該スナップショットを削除する。
- **ghq で取得したリポジトリは即 Ctrl-L の候補に入る:** zoxide は cd 時にしか記録しないため、zshrc の `ghq` ラッパー関数が `ghq get`/`clone`/`create`/`migrate` の実行前後で `ghq list` を比べ、新しく増えたリポジトリだけを `zoxide add` する。対話 shell 専用なので、install.sh 等のスクリプトから取得したものは対象外（必要なら `scripts/seed-zoxide.sh` で一括登録）。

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

stdin で受けた patch を、実行中のターミナルアプリの機能で色付き横二列（side-by-side）表示する。主用途は Claude Code セッションでの diff レビュー: Claude Code の TUI は Bash 出力の ANSI 色を strip し side-by-side 表示も未対応（上流 issue #18728 ほか）のため、ターミナル側で表示する。Ghostty では AppleScript で**現在タブを下分割**（`--tab` なら現在ウィンドウの新規タブ）して git-split-diffs + less で表示し、cmux では内蔵の `cmux diff` viewer に委譲する。

**使い方:**

```sh
git diff | show-diff                                      # 作業ツリーの diff を下ペインに
git show HEAD | show-diff --title "課題名 — HEAD の diff"  # タイトル付き（タブ一覧で識別できる）
git diff main...topic | show-diff --tab                   # 大きい diff は新規タブで
```

**表示中の操作（ペイン/タブの中身は less）:**

- スクロール: `j`/`k`・スペース、検索: `/<パターン>`
- **閉じる: `q`**。less 終了と同時にシェルが `exit` し、ペイン/タブごと自動で閉じる（閉じ忘れて残っているペインも `q` でよい。万一 less が終わってシェルだけ残っていたら `exit` で閉じる）

**オプション**（正確な仕様は `show-diff --help` とスクリプト冒頭コメントが正）:

- `--title <text>`: タブタイトル・cmux diff タイトル。「<セッションの課題> — <diff の対象>」の形を推奨（repo@branch のような機械的な名前は並行セッション下で識別に役立たない）
- `--tab`: ペイン分割でなく現在ウィンドウの新規タブで開く（大きい diff 向け）
- `--direction down|right|up|left`: 分割方向（既定 down。横二列 diff は幅が要るので全幅を保つ下分割が既定）
- `--match <substr>`: タブタイトルに <substr> を含むターミナルの隣に開く（既定は最前面ウィンドウのフォーカス中ターミナル。Claude Code はタブタイトルに会話要約を付けるので、セッションを指名して開ける）

**前提・注意:**

- 対応端末は Ghostty 1.3+（AppleScript 対応版）と cmux。それ以外では exit 3 でエラーメッセージを出して終わる（その場合はチャットの fenced diff 等で代替）
- Claude Code から呼ぶ場合はサンドボックス外実行（要承認）になる（osascript / cmux ソケットがサンドボックス遮断のため）
- patch は `$TMPDIR` の一時ファイル経由で受け渡す。通常はペイン側が表示後に削除し、cmux 経路など残った分も OS の TMPDIR 掃除で消える
- Ghostty のウィンドウが 1 枚も無いと `could not drive Ghostty via AppleScript` で exit 3（先にウィンドウを開いてから使う）

運用規約（いつ・どう使うか、開く前のチャット宣言）は eumesy/claude の CLAUDE.md「diff の見せ方」、Ghostty AppleScript の実装 gotcha は skill `ghostty-terminal-automation` を参照。

## LaTeX 執筆環境

執筆は VS Code + LaTeX Workshop で、Overleaf 同等の操作感になるよう設定してある。

- **ビルド**: 各プロジェクトの `latexmkrc` に一元化（例: ISCIE 原稿は platex → dvipdfmx、SyncTeX 有効）。ローカル（MacTeX、brew cask `mactex-no-gui`）と Overleaf で同一のビルドになる
- **エディタ操作**: `⌘S` / `C-x C-s` = 保存で自動ビルド、`⌘Enter` / `Ctrl+.` = 手動ビルド（完了後 PDF がカーソル行へ自動スクロール）、PDF 上のダブルクリック = ソースの該当行へジャンプ、`⌥;` = 行コメントのトグル、.tex はソフトラップ表示
- **PDF 表示**: LaTeX Workshop のタブ内ビューアに一本化（前述の「拡張機能の依存・競合メモ」参照）
- **数式プレビュー**: 数式にマウスホバーでポップアップ表示（LaTeX Workshop 標準）。さらに自作拡張 `latex-auto-mathpreview`（`vscode/extensions/`）が、.tex を開いたとき Math Preview Panel を自動で開いて **.tex エディタの直下**に配置し（右列の PDF を侵食しない）、フォーカスをエディタに戻す。カーソルが数式内にある間、パネルにライブレンダリングされる。プレビューは MathJax レンダリングのため実 TeX と差異があり、`vscode/latex-preview-macros.tex` にプレビュー専用の吸収マクロを定義してある（settings.json の `latex-workshop.hover.preview.newcommand.newcommandFile` が参照。実ビルドには無関係）: (1) MathJax が知らないコマンド（`\mathds`, `\textsc` 等）の見た目代替、(2) 負スペース（`\!` 等）・lap 系（`\mathclap` 等）の無効化 — 行頭・行末にあると MathJax の SVG が数式の端をクリップして見切れるため。副作用としてプレビューの字間は実 PDF よりやや広めになる。マクロファイルは保存すれば次のレンダリングから反映（Reload Window 不要）。newcommandFile の絶対パスはマシン依存（`/Users/sho` 前提。存在しないマシンでは黙って無効になるだけでエラーにはならない）。mathtools 系（`\coloneqq` 等）は同 `hover.preview.mathjax.extensions` で対応。プレビューは MathJax レンダリングのため、MathJax が知らないパッケージ由来コマンド（`\mathds`, `\textsc` 等）の見た目代替を `vscode/latex-preview-macros.tex` に定義してある（settings.json の `latex-workshop.hover.preview.newcommand.newcommandFile` が参照。実ビルドには無関係）。mathtools 系（`\coloneqq` 等）は同 `hover.preview.mathjax.extensions` で対応
- **Overleaf 同期**: git bridge で同期（`git clone https://git.overleaf.com/<projectId>`）。co-author が Overleaf 上でコメント・添削している間は push を凍結する（コメントは git で運ばれず、push で位置ずれ・消失しうるため）
- **バージョン管理**: 1 指示 1 commit。GitHub ミラー remote へは commit ごと自動 push、Overleaf への push のみ都度確認。規約の実体は Claude skill [`skills/latex-git-workflow/`（eumesy/claude リポジトリ内）](https://github.com/eumesy/claude/blob/main/skills/latex-git-workflow/SKILL.md)

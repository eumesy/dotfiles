# dotfiles

Mac のセットアップを 1 コマンドで再現するためのリポジトリ。

## アプリ一覧

`login` = ログイン時に起動、`dock` = Dock に追加、`settings` = repo で管理している設定。編集方法は「アプリごとの設定（APPS.tsv）」節を参照。

<!-- APPS:BEGIN 自動生成: scripts/gen-readme.sh。手で編集しない -->

| app | login | dock | settings | note |
|---|:-:|:-:|---|---|
| Raycast | yes |  |  | ランチャー兼ウィンドウ配置。アプリ内の Launch at login はオフにする（二重起動を防ぐ） |
| Ghostty |  | yes | [`ghostty/config`](ghostty/config)<br>[`TERMINAL_APPEARANCE.conf`](TERMINAL_APPEARANCE.conf) | ターミナル |
| cmux |  |  | [`cmux/cmux.json`](cmux/cmux.json)<br>[`ghostty/config`](ghostty/config)<br>[`TERMINAL_APPEARANCE.conf`](TERMINAL_APPEARANCE.conf) | AI エージェント並走用ターミナル |
| Rex | yes | yes | [`scripts/rex-appearance.sh`](scripts/rex-appearance.sh)<br>[`TERMINAL_APPEARANCE.conf`](TERMINAL_APPEARANCE.conf) | 端末マルチプレクサ。キーは Rex の初期設定のまま。アプリ内の Open Rex at login はオフにする（二重起動を防ぐ） |
| Orca | yes | yes |  | AI エージェントを worktree ごとに並走させるアプリ |
| iTerm |  |  | [`iterm2/profiles.json`](iterm2/profiles.json)<br>[`TERMINAL_APPEARANCE.conf`](TERMINAL_APPEARANCE.conf) | ターミナル |
| Visual Studio Code |  |  | [`vscode/settings.json`](vscode/settings.json)<br>[`vscode/keybindings.json`](vscode/keybindings.json)<br>[`vscode/extensions`](vscode/extensions) | 普段の同期は Settings Sync が主 |
| Claude |  |  | [`install.sh`](install.sh) | ダークモードだけを設定 |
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

install.sh が導入するもの:

- [`Brewfile`](Brewfile) にあるアプリとツール
- VS Code の拡張
- 各種の設定ファイル
- 研究用のリポジトリ eumesy/research-env（`~/ghq` 配下に clone する。自動同期の対象外なので、更新は手動で pull する）

途中で失敗したときや設定を更新したときは、何度でも実行し直してよい。

初回だけ注意すること:

- **MacTeX に時間がかかる**: ダウンロードとインストールが終わるまで待つ。
- **GitHub へのログインで一度止まる**: 次の順に操作する。端末でのパスワード入力は要らない。
  1. 端末の表示に従って Enter を押すと、ブラウザが開く。
  2. ブラウザで GitHub に未ログインなら、ログインする。
  3. ワンタイムコードを貼り付けて承認する（コードはコピー済み）。
- **先に開いていた端末には zsh の設定が効いていない**: 新しいタブを開くか、それぞれの端末（Rex のセッションを含む）で `exec zsh -l` を実行する。

<!-- install.sh の完了メッセージがこのアンカーにリンクしている -->
<a name="manual-steps"></a>

### install.sh 完了後の手動ステップ

install.sh は最後に、まだ済んでいない手順だけを順に案内する。ログイン画面やアプリは自動で開くので、Mac の名前の入力、ブラウザでの承認や設定、権限の許可だけを行う。後回しにした手順は、次のコマンドで再開できる（`--status` を付けると完了状況だけを表示する）。Karabiner-Elements と Raycast は、権限を許可し忘れていても完了と表示されるので注意する。

```sh
~/dotfiles/scripts/setup-steps.sh
```

端末ごとに一度だけ必要な手順（Tailscale の MagicDNS と HTTPS Certificates は最初の 1 台だけ）:

<!-- MANUAL_STEPS:BEGIN 自動生成: scripts/gen-readme.sh。手で編集しない -->

1. **Mac の名前を決める**: 端末で聞かれるので、好きな名前（例: `studio`。英数字とハイフンだけ）を入力し、続けて Mac のパスワードを入力する。コンピュータ名・`<名前>.local`・ホスト名の 3 つがまとめて設定される。手動なら、またはあとで変えるなら `~/dotfiles/scripts/set-hostname.sh`
2. **Claude Code にログイン**: ブラウザが開くので、Claude のアカウントで承認する。手動なら `claude auth login`
3. **Codex にログイン**: ブラウザが開くので、ChatGPT のアカウント（有料プラン）で承認する。手動なら `codex login`
4. **Antigravity CLI（Gemini）にログイン**: ブラウザが開くので、Google アカウントで承認する。手動なら `agy login`
5. **VS Code で Settings Sync を有効にする**: VS Code で `Cmd+Shift+P` →「Settings Sync: Turn On」→ Sign in を押し、GitHub アカウントでログインする。手元とクラウドの設定のどちらを使うか聞かれたら、クラウド側（Replace Local）を選ぶ
6. **Karabiner-Elements を許可する**: アプリの案内に従い、System Settings でドライバ（システム機能拡張）を承認する。続けて Privacy & Security → System & App Protection Override（macOS 27.0〜27.2 は Device Control and Data Access、26 以前は Accessibility）で Karabiner-Core-Service をオンにする。一覧に無ければ `+` → `Cmd+Shift+G` で `/Applications/Karabiner-Elements.app/Contents/Helpers/Karabiner-Core-Service.app` を追加する。キーボードの種類を聞かれたら、物理 US 配列なら ANSI を選ぶ
7. **Raycast の初期設定**: アプリの案内に従って最後まで進め、System Settings の Privacy & Security → System & App Protection Override（macOS 27.0〜27.2 は Device Control and Data Access、26 以前は Accessibility）で Raycast をオンにする（ウィンドウ配置に必要）。Launch at login はオフにする（自動起動は repo 側で設定済み）
8. **Tailscale にログイン**: アプリの案内に従い、System Settings の General → Login Items & Extensions → Network Extensions の ⓘ で Tailscale Network Extension をオンにし、Touch ID かパスワードで認証して Done を押す（macOS 14 以前は Privacy & Security で Allow を押して認証する）。VPN 構成の追加を求められたら Allow を押す。続けてメニューバーの Tailscale アイコンからログインし、ブラウザで承認する（他の端末と同じアカウントを使う）。最後にアプリの設定で Start on Login をオフにする（自動起動は repo 側で設定済み）
9. **tailscale コマンドを端末で使えるようにする**: Tailscale アプリの Settings → CLI integration を開き、画面の案内に従って追加する（管理者の認証を求められたら承認する）
10. **Tailscale の MagicDNS と HTTPS Certificates を有効にする**: Tailscale を接続した状態で行う（切断中は、有効にしても完了と判定されない）。ブラウザで開く管理画面の DNS ページ（<https://console.tailscale.com/admin/dns>）で、MagicDNS を Enable にし（有効ならそのまま）、続けて HTTPS Certificates の Enable HTTPS を押して、端末名と tailnet の DNS 名が公開台帳に載ることの確認に同意する。知られたくない端末名があれば、その前に Machines ページ（<https://console.tailscale.com/admin/machines>）の端末のメニュー → Edit machine name で改名する。tailnet 全体の設定なので、1 台で済ませれば他の端末では不要
11. **Rex に端末共通の見た目を反映する**: Rex が開くので、初回の案内が出たら最後まで進める。端末の表示に従い、Rex の設定（`Cmd+,`）→ General の Remote Control をオンにして Enter を押すと、フォント・ダーク固定・配色が自動で設定される。続けて Remote Control をオフに戻し（オンの間は、他のプログラムからも Rex を操作できるため）、Open Rex at login もオフにして（自動起動は repo 側で設定済み）、Enter を押す。手動で始めるなら `~/dotfiles/scripts/rex-appearance.sh apply`

<!-- MANUAL_STEPS:END -->

必要になったときだけ行うもの:

- **Mac の名前を変える**: `~/dotfiles/scripts/set-hostname.sh` を実行し、新しい名前と Mac のパスワードを入力する（`~/dotfiles/scripts/set-hostname.sh studio` のように名前を渡してもよい）。今の名前も表示されるので、確認だけなら空のまま Enter を押してやめる。開いている端末の表示は、新しいタブから変わる。他の端末から `<名前>.local` で接続しているなら、接続先を新しい名前に直す。Tailscale の端末名は [Machines ページ](https://console.tailscale.com/admin/machines)で確認し、古いままなら端末のメニュー → Edit machine name で直す。
- **Overleaf のプロジェクトを手元に置く**: `git clone https://git.overleaf.com/<projectId>`（URL は Overleaf の Menu → Git に表示される）。ユーザー名は `git`、パスワードは Overleaf の Account Settings → Git integration tokens で発行したトークン。一度入力すれば Keychain に保存される。
- **Mac 2 台を有線で直結して画面共有を使う**: [`macos/ethernet-direct.md`](macos/ethernet-direct.md) の手順で設定する。

## 複数 Mac での運用（変更の同期）

設定は 3 つの経路で同期される: この repo、[eumesy/claude](https://github.com/eumesy/claude)（Claude Code の設定）、VS Code の Settings Sync。

### 変更した端末側

- 設定を変えたら commit し、**その場で push** する。放置すると、他の端末での変更とコンフリクトしやすくなる。
- アプリの設定画面で変えた内容も、この repo の差分として現れることがある。`git status` で気づいたら commit & push する。

### 他の端末側（変更を受け取る）

1 時間ごとに自動で取り込まれる。ふだんは何もしなくてよく、次の通知が出たときだけ対応する。

| 通知の内容 | すること |
|---|---|
| 構成が変わる更新を取り込んだ | `~/dotfiles/install.sh` を再実行する（TeX の年次版が変わったときなど、パスワードを聞かれることがある） |
| Claude 設定の更新を取り込んだ | 通知に出たコマンドで変更内容を確認する（設定はすでに反映されている） |
| pull が失敗した | 下の「コンフリクトの解消」を行う |
| 未 commit 差分の復元がコンフリクトした | 通知に出た repo で該当ファイルを直し、`git add <ファイル>` → `git stash drop` を実行する。残った変更は commit & push する |

コンフリクトの解消（通知に出た repo のディレクトリで行う）:

1. `git pull --rebase --autostash` を実行する。
2. コンフリクトしたファイルを直す。`vscode/` 配下は、Settings Sync が同期した新しい方を残す。
3. `git add <ファイル>` → `git rebase --continue` を実行する。やめて元に戻すときは `git rebase --abort`。
4. `git push` する。

今すぐ取り込みたいとき（eumesy/claude も更新される）:

```sh
git -C ~/dotfiles pull --rebase --autostash && ~/dotfiles/install.sh
```

更新が届かないときは、その端末の repo が main ブランチにあるかを確認する（作業ブランチにいる間は取り込まない）。記録は `~/Library/Logs/com.eumesy.dotfiles-auto-sync.log` にある。

## アプリごとの設定（APPS.tsv）

ログイン時の起動と Dock への追加は、[`APPS.tsv`](APPS.tsv) の `login` 列と `dock` 列で決まる（値は `yes` か `-`）。編集したら `scripts/gen-readme.sh` を実行し、冒頭「アプリ一覧」の表を更新してから commit する。

- **ログイン時に起動するアプリを変える**: `login` 列を変える。次回のログインから効く。アプリ側の Launch at login はオフにする（二重起動を防ぐ）。システム設定のログイン項目には、まとめて `dotfiles-login-apps.sh` と表示される。
- **Dock に追加する**: `dock` 列を `yes` にし、各端末で install.sh を再実行する（再実行を促す通知は出ない）。`-` に戻しても Dock からは消えないので、手で外す。
- **アプリを追加する**: [`Brewfile`](Brewfile) と APPS.tsv に 1 行ずつ足し、各端末で install.sh を再実行する。`app` 列には `/Applications` 内の名前を `.app` を除いて書く。macOS 標準アプリは Brewfile に書かず、`login` 列は `-` にする（ログイン時の起動には対応していない）。
- **端末の見た目を変える**: Ghostty・cmux・iTerm・Rex のフォントと配色、Ghostty・cmux・iTerm の文字サイズと背景の透過は、[`TERMINAL_APPEARANCE.conf`](TERMINAL_APPEARANCE.conf) で決まる（VS Code のターミナルは対象外）。編集したら `scripts/terminal-appearance.py generate` を実行し、生成されたファイルも一緒に commit する。各端末では、Ghostty・cmux は完全に終了して起動し直すと反映される。iTerm は通常そのまま反映され、変わらなければ再起動する。Rex は `~/dotfiles/scripts/setup-steps.sh` を実行し、案内に従って反映する（実行を促す通知は出ない）。

## VS Code 設定の管理方針

設定・拡張・キーバインドは、VS Code の **Settings Sync** が全端末に同期する。`settings.json` と `keybindings.json` はこの repo の `vscode/` にもつながっているので、変更は repo の差分としても現れる。気づいたら commit & push する。

### 拡張機能の依存・競合メモ

- **vscode-pdf（tomoki1207.pdf）は入れない。** PDF の表示は LaTeX Workshop が行うので、入れると競合して警告が出る。
- **LaTeX Workshop は外さない。** 画面の配置を整える自作拡張 `latex-auto-mathpreview` も動かなくなる。

## Karabiner-Elements 設定

初回の権限の許可は「[install.sh 完了後の手動ステップ](#manual-steps)」で行う。

- **権限の画面の名前は macOS の版で違う**: 27.3 以降は System & App Protection Override（システムとアプリの保護の上書き）、27.0〜27.2 は Device Control and Data Access、26 以前は Accessibility。27.3 以降にも Accessibility はあるが、別の用途の一覧なので使わない。
- **キーボードの種類は、物理 US 配列なら ANSI を選ぶ**: 日本語を入力する場合も ANSI のままでよい。JIS を選ぶと `@` や `[` などの記号が刻印とずれる。選び直すときは、Karabiner-Elements の設定の Virtual Keyboard を開く。この選択は全 Mac で共有される。
- **設定を変えたとき**: 設定画面での変更は [`karabiner/`](karabiner/) の差分として現れるので、commit & push する。

## ダイアログのキーボード操作

マウスクリックが効かないとき（Screen Sharing での遠隔操作中など）は、Tab / Shift+Tab でボタンを選び、Space で押す。効かないときは、System Settings → Keyboard の Keyboard navigation がオンか確かめ、対象のアプリを起動し直す。macOS の権限ダイアログで効かないときは、ログアウトして入り直す。

## Claude Code グローバル設定

CLI と設定は install.sh が導入する。設定の実体は別リポジトリ [eumesy/claude](https://github.com/eumesy/claude) にあり、`~/.claude/` から symlink で参照している。

端末ごとのログインは「[install.sh 完了後の手動ステップ](#manual-steps)」で行う。資格情報は端末内に保存され、他の端末には同期されない（repo にも入れない）。Claude.app は install.sh がダークモードにする。ならないときは、アプリを終了して install.sh を再実行するか、アプリの Settings → Appearance → Dark を選ぶ。

### 設定を変えたいとき

- **設定・スキル全般**: `~/ghq/github.com/eumesy/claude` のファイルを編集して commit & push する。他の端末には自動で届く（「複数 Mac での運用（変更の同期）」節を参照）。
- **自分の発言の背景色**: eumesy/claude の `themes/highlight-you.json` にある `overrides.userMessageBackground` を、文字が読める濃い色（`#33260f` のような 16 進表記）に変える。反映されなければ、`/theme` で「Highlight your messages (amber)」を選び直すか Claude Code を再起動する。`settings.json` の `tui` が `fullscreen` のときだけ表示される。
- **Claude に読ませないファイル・接続させないドメイン**: eumesy/claude の `shared/SECRET_PATHS.txt` / `shared/EXFIL_DOMAINS.txt` を編集し、同 repo で `python3 scripts/generate_safety.py` を実行し、`git diff` で確認して commit & push する。`settings.json` の該当箇所は自動生成で、直接足したルールは再生成で消える。install.sh が安全の床について警告したときは、直接足したルールがあれば先に 2 つのテキストへ移し、表示されたコマンドを実行する。仕組みと方針は [`shared/SAFETY.md`](https://github.com/eumesy/claude/blob/main/shared/SAFETY.md) にある。

## OpenAI Codex CLI（検証用 agent）

Claude Code が作った成果物を、別の会社のモデルにレビューさせるための CLI。Claude Code が自動で呼び出すので、ふだん直接使う必要はない。

- **ログイン**: 端末ごとに一度、`codex login` を実行し、ブラウザで ChatGPT のアカウント（有料プラン）で承認する。
- **導入と更新**: install.sh が導入する。自動では更新されないので、`brew upgrade --cask codex` で更新する。
- **秘密情報**: `~/.codex/auth.json` はパスワードと同じ扱いにし、この repo にも eumesy/claude にも入れない。新しい Mac にはコピーせず、`codex login` をやり直す。API キーは使わない（ChatGPT のプランで足りる）。必要になった場合も、repo の外のファイルか macOS Keychain に置く。
- **設定**: `~/.codex/config.toml` は repo で管理していない。
- **Rex との連携**: Rex の中で起動した Codex が Rex のタブやペインを操作できるよう、install.sh が設定し、hook の承認まで済ませる。承認に失敗したと表示されたら、`codex` を起動して `/hooks` を開き、Rex の hook の内容を確かめて承認する。

## Google Antigravity CLI（Gemini）

Gemini をターミナルから使うための CLI で、Claude Code や Codex にあたる。コマンド名は `agy`。

- **ログイン**: 端末ごとに一度、`agy login` を実行し、ブラウザで Google アカウントで承認する。
- **対話で使う**: 作業するフォルダで `agy` を実行する。
- **1 回だけ頼む**: `agy -p "依頼"` で、結果を表示して終わる。作業フォルダのファイルを確認なしで変更することがある。また、フォルダに `.agents/` の hook や MCP の設定があると、書かれたコマンドが実行されるので、信頼できないリポジトリでは使わない。
- **質問や調査だけをさせる**: `gemini-ask "質問"` を使う。Gemini はファイルを読めるが、書き込みもコマンドの実行もできない。読ませるフォルダは `-C <フォルダ>` で選ぶ（既定は今いるフォルダ。その外は読めない）。長い質問は `gemini-ask < prompt.md` で渡す。質問、フォルダ内のファイル名、読んだファイルの内容は Google に送られる。Claude Code もこのコマンドで Gemini を呼ぶ。
- **`agy` をスクリプトから直接呼ぶ**: `--print-timeout 5m` のように上限時間を付け（既定は無制限）、`--output-format json` の `status` が `SUCCESS` かを確かめる。端末以外から呼ぶと止まったままになる不具合の報告があるので、無人で動かす処理では、呼び出し側でも時間を区切って強制終了する。
- **モデルと残量**: `agy models` で使えるモデルを、`agy usage` で利用枠の残りを確認する。モデルは `--model` で選ぶ。
- **導入と更新**: install.sh が導入する。自動では更新されないので、`brew upgrade --cask antigravity-cli` で更新する（`agy update` は使わない）。更新したら `~/dotfiles/scripts/test-gemini-ask.sh` を実行し、`NG` が出たら `gemini-ask` を使わない（読み取り専用の制限が崩れている）。
- **秘密情報**: 認証情報はこの repo にも eumesy/claude にも入れない。新しい Mac では `agy login` をやり直す。

## Finder の右クリックメニュー

Finder でフォルダを右クリックすると、その場所を直接開ける。

- **New VS Code Window Here**: VS Code で開く。
- **New iTerm2 Tab/Window Here**: iTerm2 で開く。
- **New Terminal at Folder / New Terminal Tab at Folder**: macOS 標準のターミナルで開く。

出ないときは、System Settings → Keyboard → Keyboard Shortcuts → Services → Files and Folders で該当項目をオンにする。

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

[`bin/`](bin/) にある自作コマンドは、install.sh の実行後、コマンド名だけで呼べる。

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

VS Code と LaTeX Workshop で、Overleaf に近い操作感で執筆できる。

### 操作

| したいこと | 操作 |
|---|---|
| 保存してビルドする | `⌘S` または `C-x C-s` |
| 手動でビルドする（未保存のファイルも保存される） | `⌘Enter` または `Ctrl+.` |
| PDF を開く | `⌘⌥V` |
| PDF からソースの該当行へ移る | PDF 上でダブルクリック |
| 行をコメントにする / 戻す | `⌥;` |
| 数式の仕上がりを見る | 数式にマウスを重ねる |
| 数式を書きながら仕上がりを見る | `⌘⌥M` でパネルを開き、数式の中にカーソルを置く（もう一度押すと閉じる） |

- ビルドが終わると、PDF がカーソルのある行まで自動でスクロールする。
- 数式のパネルを開くと、画面は「左上に .tex、左下に数式、右に PDF」の配置に整えられる。手で分割したペインはまとめられる。
- ビルドに失敗しても通知は出ない。ステータスバーの ✗ か、Problems パネル（`⇧⌘M`）で確認する。
- ビルドの方法は、各プロジェクトの `latexmkrc` に書く。手元と Overleaf で同じ設定が使われる。PDF を出力する設定と SyncTeX（`-synctex=1`）を必ず入れる。無いと、PDF が作られない、または PDF とソースの行き来ができない。

### 数式プレビューが PDF と違うとき

プレビューは TeX ではなく MathJax で描いているため、実際の PDF とは見た目が少し違う（字間はやや広い）。仕上がりは PDF で確認する。

プレビューでコマンドが表示されないときは、[`vscode/latex-preview-macros.tex`](vscode/latex-preview-macros.tex) に、`\newcommand{\mathds}[1]{\mathbb{#1}}` のような代わりの定義を足す。保存すると次の表示から効く。PDF には影響しない。ホームが `/Users/sho` でない端末では、`vscode/settings.json` の `newcommandFile` のパスも直す。

### TeX パッケージの追加と更新

更新は install.sh が行う。手で追加・更新するときは、`tlmgr install <パッケージ名>` のように **sudo を付けずに**実行する。`tlmgr` に限らず、TeX のコマンドは sudo で実行しない。sudo を使うと、次の install.sh でまたパスワードを求められるうえ、安全面でも問題がある（TeX のファイルは自分の権限で書き換えられるため）。

### Overleaf との同期

git で同期する。最初の clone の方法は「[install.sh 完了後の手動ステップ](#manual-steps)」の「必要になったときだけ行うもの」にある。

共著者が Overleaf 上でコメントや添削をしている間は push しない。コメントの位置がずれたり、消えたりすることがある。

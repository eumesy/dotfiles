# dotfiles

Mac のセットアップを 1 コマンドで再現.

[AI 環境の配線図](#ai)

## アプリ一覧

`login` = ログイン時に起動、`dock` = Dock に追加、`settings` = repo で管理している設定. 編集方法は「アプリごとの設定（APPS.tsv）」節.

<!-- APPS:BEGIN 自動生成: scripts/gen-readme.sh。手で編集しない -->

| app | login | dock | settings | note |
|---|:-:|:-:|---|---|
| Raycast | yes |  |  | ランチャー兼ウィンドウ配置. アプリ内の Launch at login はオフ（二重起動の防止） |
| Ghostty |  | yes | [`ghostty/config`](ghostty/config)<br>[`TERMINAL_APPEARANCE.conf`](TERMINAL_APPEARANCE.conf) | ターミナル |
| cmux |  |  | [`cmux/cmux.json`](cmux/cmux.json)<br>[`ghostty/config`](ghostty/config)<br>[`TERMINAL_APPEARANCE.conf`](TERMINAL_APPEARANCE.conf) | AI エージェント並走用ターミナル |
| Rex | yes | yes | [`scripts/rex-appearance.sh`](scripts/rex-appearance.sh)<br>[`TERMINAL_APPEARANCE.conf`](TERMINAL_APPEARANCE.conf) | 端末マルチプレクサ. キーは初期設定のまま. アプリ内の Open Rex at login はオフ（二重起動の防止） |
| Orca | yes | yes |  | AI エージェントを worktree ごとに並走 |
| Google Chrome | yes | yes |  | Web ブラウザ |
| iTerm |  |  | [`iterm2/profiles.json`](iterm2/profiles.json)<br>[`TERMINAL_APPEARANCE.conf`](TERMINAL_APPEARANCE.conf) | ターミナル |
| Visual Studio Code |  |  | [`vscode/settings.json`](vscode/settings.json)<br>[`vscode/keybindings.json`](vscode/keybindings.json)<br>[`vscode/extensions`](vscode/extensions) | 同期は Settings Sync が主 |
| Claude |  |  | [`install.sh`](install.sh) | ダークモードだけ設定 |
| Karabiner-Elements |  | yes | [`karabiner`](karabiner) | キー remap（Emacs 風、左右 Command 単体で英数 / かな など） |
| Tailscale | yes |  |  | 自分の端末同士をつなぐ VPN. アプリ内の Start on Login はオフ（二重起動の防止） |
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

install.sh が導入するもの（何度でも再実行可）:

- [`Brewfile`](Brewfile) のアプリとツール
- VS Code の拡張
- 各種の設定ファイル
- 作業用のリポジトリ（`~/ghq` 配下に clone）
  - 研究用: eumesy/research-env
  - 業績管理・Web 更新用: [eumesy/publications](https://github.com/eumesy/publications)（更新の窓口）、[eumesy/public_html](https://github.com/eumesy/public_html)（個人ページ）

初回の注意:

- **TeX Live**: 導入に数分かかる（約 2GB）. 途中で Mac のパスワードを聞かれる.
- **GitHub へのログイン**: 途中で一度止まる. 端末でのパスワード入力は不要.
  1. 端末で Enter → ブラウザが開く.
  2. GitHub に未ログインならログイン.
  3. ワンタイムコード（コピー済み）を貼り付けて承認.
- **先に開いていた端末（Rex のセッションを含む）**: zsh の設定が未反映. 新しいタブを開くか `exec zsh -l`.

<!-- install.sh の完了メッセージがこのアンカーにリンクしている -->
<a name="manual-steps"></a>

### install.sh 完了後の手動ステップ

install.sh の最後に、未完了の手順だけが順に案内される. 後回しにした手順の再開:

```sh
~/dotfiles/scripts/setup-steps.sh            # --status で完了状況だけを表示
```

- **Karabiner-Elements と Raycast**: 権限を許可し忘れても「完了」と出るので注意.

端末ごとに一度だけ（Tailscale の MagicDNS と HTTPS Certificates は最初の 1 台だけ）:

<!-- MANUAL_STEPS:BEGIN 自動生成: scripts/gen-readme.sh。手で編集しない -->

1. **Mac の名前を決める**: 端末で好きな名前（例: `studio`. 英数字とハイフンだけ）と Mac のパスワードを入力. コンピュータ名・`<名前>.local`・ホスト名がまとめて変わる. 手動・あとで変更: `~/dotfiles/scripts/set-hostname.sh`
2. **Claude Code にログイン**: ブラウザで Claude のアカウントで承認. 手動: `claude auth login`
3. **Codex にログイン**: ブラウザで ChatGPT のアカウント（有料プラン）で承認. 手動: `codex login`
4. **Antigravity CLI（Gemini）にログイン**: ブラウザで Google アカウントで承認. 手動: `agy login`
5. **VS Code で Settings Sync を有効にする**: VS Code で `Cmd+Shift+P` →「Settings Sync: Turn On」→ Sign in → GitHub アカウントでログイン. 手元とクラウドのどちらを使うか聞かれたらクラウド側（Replace Local）
6. **Chrome に AI 用のプロファイルを作る**: 普段用と分け、`AI` では Google にログインしない. 再確認は `rm ~/.local/state/dotfiles/setup-steps/chrome_ai_profile` → `~/dotfiles/scripts/setup-steps.sh`
    1. Chrome の初回起動時は、先に普段用のプロファイルを作る
    2. 右上のプロファイル一覧で `AI` を開く. なければ「Chrome プロファイルを追加」→「アカウントなしで続行」→ 名前を `AI` にする
    3. 普段用と違う色を選ぶ（`chrome://settings/manageProfile`）
    4. `AI` で Chrome にサインインしていないことを確認（`chrome://settings/people` に「Sign in to Chrome」）
    5. 同じプロファイルで Google アカウントにログインしていないことを確認（<https://www.google.com> 右上に「ログイン」）
    6. 端末で `yes` と入力して完了を記録する
7. **Karabiner-Elements を許可する**: アプリの案内に従って許可
    1. System Settings でドライバ（システム機能拡張）を承認
    2. System Settings → Privacy & Security → System & App Protection Override（macOS 27.0〜27.2 は Device Control and Data Access、26 以前は Accessibility）で Karabiner-Core-Service をオン
    3. 一覧に無ければ `+` → `Cmd+Shift+G` で `/Applications/Karabiner-Elements.app/Contents/Helpers/Karabiner-Core-Service.app` を追加
    4. キーボードの種類を聞かれたら、物理 US 配列なら ANSI
8. **Raycast の初期設定**: 初期設定と権限の許可
    1. アプリの案内を最後まで進める
    2. System Settings → Privacy & Security → System & App Protection Override（macOS 27.0〜27.2 は Device Control and Data Access、26 以前は Accessibility）で Raycast をオン（ウィンドウ配置に必要）
    3. Launch at login をオフ（自動起動は設定済み）
9. **Tailscale にログイン**: アプリの案内に従って許可し、ログイン
    1. System Settings → General → Login Items & Extensions → Network Extensions の ⓘ で Tailscale Network Extension をオン → Touch ID かパスワードで認証 → Done（macOS 14 以前は Privacy & Security で Allow → 認証）
    2. VPN 構成の追加を求められたら Allow
    3. メニューバーの Tailscale アイコンからログインし、ブラウザで承認（他の端末と同じアカウント）
    4. アプリの設定で Start on Login をオフ（自動起動は設定済み）
10. **tailscale コマンドを端末で使えるようにする**: Tailscale アプリの Settings → CLI integration で、画面の案内に従って追加（管理者の認証を求められたら承認）
11. **Tailscale の MagicDNS と HTTPS Certificates を有効にする**: tailnet 全体の設定なので 1 台で済む. Tailscale に接続した状態で行う（切断中は完了と判定されない）
    1. 知られたくない端末名があれば、Machines ページ（<https://console.tailscale.com/admin/machines>）の端末のメニュー → Edit machine name で改名（端末名と tailnet の DNS 名が公開台帳に載るため）
    2. DNS ページ（<https://console.tailscale.com/admin/dns>）で MagicDNS を Enable（有効ならそのまま）
    3. 同じページの HTTPS Certificates で Enable HTTPS → 公開台帳に載ることに同意
12. **Rex に端末共通の見た目を反映する**: フォント・ダーク固定・配色を自動で設定. 手動: `~/dotfiles/scripts/rex-appearance.sh apply`
    1. Rex が開く. 初回の案内が出たら最後まで進める
    2. Rex の設定（`Cmd+,`）→ General の Remote Control をオン → 端末で Enter → `Applied font, dark mode and theme.` と出るまで待つ
    3. Remote Control をオフ（オンの間は他のプログラムからも操作できるため）
    4. Open Rex at login をオフ（自動起動は設定済み）→ 端末で Enter

<!-- MANUAL_STEPS:END -->

必要になったときだけ:

- **Mac の名前を変える**: `~/dotfiles/scripts/set-hostname.sh`（引数で名前を渡すことも可）. 新しい名前と Mac のパスワードを入力. 空のまま Enter なら確認だけ.
  - 端末の表示: 新しいタブから変わる.
  - `<名前>.local` で接続している他の端末: 接続先を変更.
  - Tailscale の端末名: 古いままなら [Machines ページ](https://console.tailscale.com/admin/machines)で端末のメニュー → Edit machine name.
- **Overleaf のプロジェクトを手元に置く**: `git clone https://git.overleaf.com/<projectId>`
  - URL: Overleaf の Menu → Git.
  - ユーザー名: `git`
  - パスワード: Account Settings → Git integration tokens で発行したトークン. 入力は初回だけ（Keychain に保存）.
- **Mac 2 台を有線で直結して画面共有**: [`macos/ethernet-direct.md`](macos/ethernet-direct.md)
- **論文執筆の環境を整える**（常時起動の Mac、手元の Mac、iPhone・iPad）: 「[論文執筆の環境](#paper-workflow)」

## 複数 Mac での運用（変更の同期）

同期の経路は 5 つ:

- この repo
- eumesy/dotfiles-private（非公開）. 各 Mac で一度 `install.sh` を実行すると、`~/.gitconfig.local` がこの repo の `gitconfig.local` を参照する. 既定のメールは GitHub noreply. 旧アドレスは各 Mac の `~/.gitconfig.email.before-dotfiles-private` に退避. 変更は private repo の main に commit & push すると、作業中の変更がない端末に自動反映される. 認証情報は入れない.
- [eumesy/ai](https://github.com/eumesy/ai)（AI 共通の設定と道具）
- 作業用の eumesy/research-env・eumesy/publications・eumesy/public_html（作業中の変更か未 push の commit がある端末では更新されない）
- VS Code の Settings Sync

### 変更した端末側

- 設定を変えたら commit し、**その場で push**. 放置するとコンフリクトしやすい.
- アプリの設定画面での変更も差分に出ることがある. `git status` で気づいたら commit & push.

### 他の端末側（変更を受け取る）

1 時間ごとに自動で取り込み. 対応が要るのは通知が出たときだけ:

| 通知の内容 | すること |
|---|---|
| 構成が変わる更新を取り込んだ | `~/dotfiles/install.sh` を再実行（パスワードを聞かれることがある） |
| PDF プレビューの更新を取り込んだ | `~/dotfiles/install.sh` を再実行 |
| Claude 設定の更新を取り込んだ | 通知のコマンドで内容を確認（設定は反映済み） |
| pull が失敗した | 下の「コンフリクトの解消」 |
| 未 commit 差分の復元がコンフリクトした | 通知の repo で該当ファイルを直し、`git add <ファイル>` → `git stash drop`. 残った変更は commit & push |

コンフリクトの解消（通知の repo で）:

1. `git pull --rebase --autostash`
2. コンフリクトしたファイルを直す. `vscode/` 配下は Settings Sync が同期した新しい方を残す.
3. `git add <ファイル>` → `git rebase --continue`（中止は `git rebase --abort`）
4. `git push`

今すぐ取り込む（eumesy/ai も更新）:

```sh
git -C ~/dotfiles pull --rebase --autostash && ~/dotfiles/install.sh
```

更新が届かないとき:

- repo が main ブランチ（eumesy/public_html は master）にあるか確認. 作業ブランチにいる間は取り込まない.
- ログ: `~/Library/Logs/com.eumesy.dotfiles-auto-sync.log`

### repo を改名するとき

1. GitHub で改名し、[`REPO_RENAMES.tsv`](REPO_RENAMES.tsv) に旧名と新名の行（タブ区切り）を足す. この repo 自体の改名は対象外.
2. 旧名の参照を直して commit & push. 探し方: この repo と改名した repo で `git grep <旧名>`.
3. 各 Mac で Claude をすべて終了し、`~/dotfiles/install.sh` を実行. フォルダの改名、リンクの張り直し、旧名の削除まで行う. 未 push の変更は残る.
   - 旧名と新名のフォルダが両方ある Mac では何もせず、確認するコマンドを表示する. 旧フォルダに必要な変更が無いか確かめて、手で消す.
4. 全 Mac で済んだら、`REPO_RENAMES.tsv` の行は消してよい. 旧名で新しい repo を作るなら、その前に必ず消す.

## アプリごとの設定（APPS.tsv）

ログイン時の起動と Dock への追加は [`APPS.tsv`](APPS.tsv) の `login` 列と `dock` 列（`yes` か `-`）. 編集したら `scripts/gen-readme.sh` で「アプリ一覧」を更新して commit.

- **ログイン時に起動するアプリを変える**: `login` 列を変更. 次回のログインから有効.
  - アプリ側の Launch at login はオフ（二重起動の防止）.
  - システム設定のログイン項目での表示名は `dotfiles-login-apps.sh`.
- **Dock に追加する**: `dock` 列を `yes` にし、各端末で install.sh を再実行（通知は出ない）. `-` に戻しても消えないので手で外す.
- **アプリを追加する**: [`Brewfile`](Brewfile) と APPS.tsv に 1 行ずつ足し、各端末で install.sh を再実行.
  - `app` 列: `/Applications` 内の名前から `.app` を除いたもの.
  - macOS 標準アプリ: Brewfile には書かない. `login` 列は `-`（ログイン時の起動は非対応）.
- **端末の見た目を変える**: [`TERMINAL_APPEARANCE.conf`](TERMINAL_APPEARANCE.conf) を編集 → `scripts/terminal-appearance.py generate` → 生成されたファイルも一緒に commit.
  - 対象: Ghostty・cmux・iTerm・Rex のフォントと配色. 文字サイズと背景の透過は Rex 以外. VS Code のターミナルは対象外.
  - Ghostty・cmux への反映: 完全に終了して起動し直す.
  - iTerm への反映: 自動. 変わらなければ再起動.
  - Rex への反映: 各端末で `~/dotfiles/scripts/setup-steps.sh`（通知は出ない）.

## VS Code 設定の管理方針

- 設定・拡張・キーバインドは **Settings Sync** が全端末に同期.
- `settings.json` と `keybindings.json` の変更は、この repo の `vscode/` の差分にも出る. 気づいたら commit & push.

### 拡張機能の依存・競合メモ

- **vscode-pdf（tomoki1207.pdf）は入れない**: PDF を表示する LaTeX Workshop と競合.
- **LaTeX Workshop は外さない**: 自作拡張 `latex-auto-mathpreview`（画面の配置を整える）も動かなくなる.

## Karabiner-Elements 設定

初回の権限の許可は「[install.sh 完了後の手動ステップ](#manual-steps)」.

- **権限の画面の名前**: macOS の版で違う.
  - 27.3 以降: System & App Protection Override（システムとアプリの保護の上書き）. Accessibility もあるが別の用途.
  - 27.0〜27.2: Device Control and Data Access
  - 26 以前: Accessibility
- **キーボードの種類**: 物理 US 配列なら、日本語を入力する場合も ANSI. JIS だと `@` や `[` などの記号がずれる. 変更は設定の Virtual Keyboard から. 全 Mac で共有.
- **設定を変えたとき**: [`karabiner/`](karabiner/) の差分に出るので commit & push.

## ダイアログのキーボード操作

マウスクリックが効かないとき（Screen Sharing での遠隔操作中など）: Tab / Shift+Tab でボタンを選び、Space で押す.

これも効かないとき:

- System Settings → Keyboard の Keyboard navigation がオンか確認し、対象のアプリを再起動.
- macOS の権限ダイアログなら、ログアウトして入り直す.

## AI

### 手元で Mac Studio の画面を操作する

```mermaid
flowchart LR
    air["MacBook Air"] ---|Thunderbolt| dock["CalDigit TS4"]
    dock ---|Ethernet 直結| studio["Mac Studio"]
```

MacBook Air の「画面共有」で Mac Studio の直結用 IPv4 アドレスを指定する. インターネットには普段どおり Wi-Fi で接続する. [配線と設定の手順](macos/ethernet-direct.md)

### 外出先から Mac Studio に接続する

外出先の端末を同じ Tailscale ネットワークに参加させた場合の接続例.

```mermaid
flowchart LR
    subgraph vpn["Tailscale（インターネット経由）"]
        phone["iPhone"] -.- studio["Mac Studio"]
        pad["iPad"] -.- studio
        air["MacBook Air"] -.- studio
    end
```

MacBook Air の「画面共有」では、Mac Studio の Tailscale 上の名前か IP アドレスを指定し、直結用とは別に保存する.

### Mac でエージェントを使う

```mermaid
flowchart LR
    rex["Rex"] -->|ターミナルで起動| claude["Claude Code"]
    rex -->|ターミナルで起動| codex["Codex CLI"]
    claude -->|レビューを依頼| codex
    claude -->|gemini-ask で調査を依頼| gemini["Gemini"]
    orca["Orca"] -->|worktree ごとに起動| agent["Codex"]
```

### GitHub から作業先の Mac にリポジトリを取得する

```mermaid
flowchart TD
    github["GitHub · eumesy/dotfiles"] -->|ghq get eumesy/dotfiles| repo["~/ghq/github.com/eumesy/dotfiles"]
    repo -->|Rex で移動| cli["CLI の作業ディレクトリ"]
    repo -->|プロジェクトとして開く| orca["Orca"]
    orca --> a["worktree A"]
    orca --> b["worktree B"]
```

画面共有で Mac Studio を操作しているときは、Mac Studio 側のファイルを編集する. もう一方の Mac に変更を届けるには [複数 Mac での運用](#複数-mac-での運用変更の同期) を参照.

## Claude Code グローバル設定

- **導入**: CLI も設定も install.sh.
- **設定の実体**: [eumesy/ai](https://github.com/eumesy/ai). `~/.claude/` から symlink で参照.
- **ログイン**: 端末ごとに必要. 「[install.sh 完了後の手動ステップ](#manual-steps)」で行う. 資格情報は同期されず、repo にも入れない.
- **Claude.app のダークモード**: install.sh が設定. ならなければ、アプリを終了して install.sh を再実行するか、アプリの Settings → Appearance → Dark.

### 設定を変えたいとき

- **設定・スキル全般**: `~/ghq/github.com/eumesy/ai` を編集して commit & push. 他の端末には自動で届く.
- **自分の発言の背景色**: eumesy/ai の `themes/highlight-you.json` の `overrides.userMessageBackground` を、文字が読める濃い色（例: `#33260f`）に変更.
  - 反映されないとき: `/theme` で「Highlight your messages (amber)」を選び直すか、Claude Code を再起動.
  - 表示の条件: `settings.json` の `tui` が `fullscreen`.
- **Claude に読ませないファイル・接続させないドメイン**: 編集は eumesy/ai で. 仕組みと方針は [`shared/SAFETY.md`](https://github.com/eumesy/ai/blob/main/shared/SAFETY.md).
  1. `shared/SECRET_PATHS.txt` / `shared/EXFIL_DOMAINS.txt` を編集. `settings.json` に直接足したルールは再生成で消える.
  2. `python3 scripts/generate_safety.py`
  3. `git diff` で確認して commit & push.
  - install.sh が安全の床について警告したとき: `settings.json` に直接足したルールがあれば上の 2 ファイルへ移してから、表示されたコマンドを実行.

## OpenAI Codex CLI（検証用 agent）

Claude Code の成果物を、別の会社のモデルにレビューさせる CLI. Claude Code が自動で呼ぶので、直接使う必要はない.

- **ログイン**: 端末ごとに一度、`codex login` → ブラウザで ChatGPT のアカウント（有料プラン）で承認.
- **導入**: install.sh.
- **更新**: `brew upgrade --cask codex`（自動更新なし）
- **秘密情報**: `~/.codex/auth.json` はパスワードと同じ扱い. どの repo にも入れない. 新しい Mac にはコピーせず `codex login`.
- **API キー**: 不要（ChatGPT のプランで足りる）. 使う場合は repo の外のファイルか macOS Keychain に置く.
- **設定**: `~/.codex/config.toml` は repo の管理外.
- **Rex との連携**: Rex 内の Codex が Rex のタブやペインを操作できる. install.sh が設定. hook の承認に失敗と出たら、`codex` → `/hooks` で Rex の hook の内容を確かめて承認.

## Google Antigravity CLI（Gemini）

Gemini をターミナルから使う CLI. コマンド名は `agy`.

- **ログイン**: 端末ごとに一度、`agy login` → ブラウザで Google アカウントで承認.
- **対話で使う**: 作業するフォルダで `agy`.
- **1 回だけ頼む**: `agy -p "依頼"`
  - ファイルを確認なしで変更することがある.
  - 信頼できないリポジトリでは使わない. `.agents/` の hook や MCP の設定にあるコマンドが実行される.
- **質問や調査だけをさせる**: `gemini-ask "質問"`. ファイルの読み取りだけで、書き込みもコマンドの実行も不可. Claude Code もこれで Gemini を呼ぶ.
  - 読ませるフォルダ: `-C <フォルダ>`（既定は今いるフォルダ. その外は読めない）
  - 長い質問: `gemini-ask < prompt.md`
  - Google に送られるもの: 質問、フォルダ内のファイル名、読んだファイルの内容.
- **`agy` をスクリプトから直接呼ぶ**:
  - `--print-timeout 5m` のように上限時間を付ける（既定は無制限）.
  - `--output-format json` の `status` が `SUCCESS` かを確認.
  - 無人で動かすなら、呼び出し側でも時間を区切って強制終了. 端末以外から呼ぶと止まったままになる不具合の報告あり.
- **モデル**: 一覧は `agy models`、選択は `--model`.
- **利用枠の残り**: `agy usage`
- **導入**: install.sh.
- **更新**: `brew upgrade --cask antigravity-cli`（自動更新なし. `agy update` は使わない）→ `~/dotfiles/scripts/test-gemini-ask.sh`. `NG` が出たら `gemini-ask` は使わない（読み取り専用の制限が崩れている）.
- **秘密情報**: 認証情報はどの repo にも入れない. 新しい Mac では `agy login`.

## Finder の右クリックメニュー

フォルダを右クリックして、その場所を開く:

- **New VS Code Window Here**: VS Code
- **New iTerm2 Tab/Window Here**: iTerm2
- **New Terminal at Folder / New Terminal Tab at Folder**: macOS 標準のターミナル

出ないとき: System Settings → Keyboard → Keyboard Shortcuts → Services → Files and Folders で該当項目をオン.

## zsh / シェル設定

install.sh がホームディレクトリに symlink:

- [`zsh/zshrc`](zsh/zshrc): 普段の操作の設定（キー操作、エイリアス、補完、プロンプトなど）と PATH. キー操作とエイリアスの説明はコメントにある.
- [`zsh/zshenv`](zsh/zshenv): スクリプトも含むすべての zsh に効く環境変数（表示言語など）
- [`zsh/zprofile`](zsh/zprofile): Homebrew の PATH. 普段は編集しない.

### 知っておくと便利なこと

- **変更の反映**:
  - zshrc の編集: 開いている端末で Enter.
  - エイリアスなどの削除: `reload`
  - 環境変数（`export`）の削除、zshenv の変更: 新しいタブを開く.
  - 起動中の Claude Code: 次のセッションから.
- **リポジトリへの移動**: 端末で `ghq get` したリポジトリは、すぐ `Ctrl-L` の候補に出る. スクリプトや Claude Code が取得したものは `~/dotfiles/scripts/seed-zoxide.sh` でまとめて登録（過去に `cd` した場所も登録される）.
- **コマンドのメッセージは英語**: 1 回だけ日本語にするなら `LANGUAGE=ja_JP wget ...`（日本語訳を持つコマンドだけ）.

## git

設定は install.sh が行う. 手動の設定は不要.

### GitHub へのログイン

端末ごとに一度だけ. 通常は install.sh の途中で済む. 確認は `gh auth status`.

ログインし直すとき:

1. `gh auth login --hostname github.com --git-protocol https --web --clipboard`
2. Enter → ブラウザが開く（開かなければ <https://github.com/login/device>）.
3. ワンタイムコード（コピー済み）を貼り付け、Continue → Authorize.

### diff の表示

`git diff` / `git show` / `git log -p` は、端末内で左右 2 列・色付き（[git-split-diffs](https://github.com/banga/git-split-diffs)）.

- 長い差分: スクロールして読み、`q` で閉じる.
- 通常の表示: `git --no-pager diff`
- 配色の変更: `git config --global split-diffs.theme-name github-dark-dimmed`（既定は `dark`. ほかに `arctic` など）

設定の理由は [`install.sh`](install.sh) の「6. git」のコメント.

## 自作 CLI（bin/）

[`bin/`](bin/) のコマンド. install.sh の実行後、コマンド名だけで呼べる.

### show-diff — ターミナルに色付き横二列 diff を表示する

使える端末は Ghostty（1.3 以降）と cmux. ほか（iTerm2、VS Code など）ではエラー.

```sh
git diff | show-diff                                      # 作業ツリーの diff を下ペインに
git show HEAD | show-diff --title "課題名 — HEAD の diff"  # タイトル付き（タブ一覧で識別できる）
git diff main...topic | show-diff --tab                   # 大きい diff は新規タブで（Ghostty のみ）
```

Ghostty での操作:

- スクロール: `j` / `k` / スペース
- 検索: `/<パターン>`
- 閉じる: `q`（ペインやタブごと）

オプション（`--title` 以外は Ghostty 専用）:

- `--title <text>`: タイトル
- `--tab`: 新しいタブで開く.
- `--direction down|right|up|left`: ペインを開く方向（既定は `down`）
- `--match <substr>`: タイトルに `<substr>` を含むタブに開く. 省略時や見つからないときは今のタブ. `--tab` とは併用不可.

`could not drive Ghostty via AppleScript` と出たら、Ghostty のウィンドウを開いてやり直す. 開いているのに出るなら、1.3 以降か確認. 仕組みと制約は [`bin/show-diff`](bin/show-diff) の冒頭コメント.

## LaTeX 執筆環境

VS Code と LaTeX Workshop で、Overleaf に近い操作感.

### 操作

| したいこと | 操作 |
|---|---|
| 保存してビルド | `⌘S` または `C-x C-s` |
| 手動でビルド（未保存のファイルも保存） | `⌘Enter` または `Ctrl+.` |
| PDF を開く | `⌘⌥V` |
| PDF からソースの該当行へ | PDF 上でダブルクリック |
| 行をコメントにする / 戻す | `⌥;` |
| 数式の仕上がりを見る | 数式にマウスを重ねる |
| 数式を書きながら仕上がりを見る | `⌘⌥M` でパネルを開き（もう一度で閉じる）、数式の中にカーソルを置く |

- **ビルド後**: PDF がカーソルのある行まで自動でスクロール.
- **数式のパネルを開いたとき**: 配置は「左上に .tex、左下に数式、右に PDF」. 手で分割したペインはまとめられる.
- **ビルドの失敗**: 通知は出ない. ステータスバーの ✗ か Problems パネル（`⇧⌘M`）で確認.
- **ビルドの方法**: 各プロジェクトの `latexmkrc` に書く（Overleaf と共通）. 必須の設定は 2 つ:
  - PDF の出力: 無いと PDF が作られない.
  - SyncTeX（`-synctex=1`）: 無いと PDF とソースを行き来できない.

### 数式プレビューが PDF と違うとき

- **見た目が少し違う**: 仕様（TeX ではなく MathJax で描画. 字間はやや広い）. 仕上がりは PDF で確認.
- **コマンドが表示されない**: [`vscode/latex-preview-macros.tex`](vscode/latex-preview-macros.tex) に代わりの定義を足す（例: `\newcommand{\mathds}[1]{\mathbb{#1}}`）. 保存後、次の表示から有効. PDF には影響しない.
- **ホームが `/Users/sho` でない端末**: `vscode/settings.json` の `newcommandFile` のパスも直す.

### TeX パッケージの追加と更新

- **更新**: install.sh が行う.
- **手で追加**: `tlmgr install <パッケージ名>`
- **年次版の入れ替え**（毎年春ごろ. install.sh の TeX の更新が `is older than remote repository` で失敗したら）:
  1. MacTeX を Homebrew で入れた Mac だけ、最初の 1 回: `brew uninstall --cask mactex-no-gui`（今の TeX は消える）
  2. `~/dotfiles/scripts/install-texlive.sh`
  3. 新しい端末を開く. 古い版は `/usr/local/texlive/<年>` に残るので、不要なら削除.
- **MacTeX を Homebrew で入れた Mac**: 春の `brew upgrade` は約 7GB の MacTeX を取得する. 避けるには、その前に上の 1 と 2 を行う.
- **説明書**: 手元には入らない. [texdoc.org](https://texdoc.org) で読む.
- **TeX のコマンドに sudo を付けない**: 次の install.sh でまたパスワードを聞かれる. 自分の権限で書き換えられるファイルを root で実行することになり、危険.

### Overleaf との同期

- git で同期. 最初の clone は「[install.sh 完了後の手動ステップ](#manual-steps)」の「必要になったときだけ」.
- 共著者が Overleaf 上でコメントや添削をしている間は push しない. コメントの位置がずれたり消えたりする.

<!-- install.sh の完了メッセージがこのアンカーにリンクしている -->
<a name="paper-workflow"></a>

## 論文執筆の環境

原稿と AI は常時起動の Mac で動かし、手元の Mac・iPhone・iPad の Orca から操作する. 設定する機器のところだけを読む.

### 常時起動の Mac

1. **スリープを止める**: ターミナルで `sudo pmset -c sleep 0`. 電源につないでいる間だけ有効. 画面は消える.
2. **PDF のプレビューを動かす**: ほかの機器から論文の PDF を見られるようにする. 先に[手動ステップ](#manual-steps)の Tailscale の 3 件を済ませる.
    1. 設定ファイルを作る: `mkdir -p ~/.config/paper-preview && cp -n ~/ghq/github.com/eumesy/research-env/paper-workflow/preview/PROJECTS.example.json ~/.config/paper-preview/PROJECTS.json`
    2. `~/.config/paper-preview/PROJECTS.json` を原稿に合わせて直す. 項目の説明は `~/ghq/github.com/eumesy/research-env/paper-workflow/preview/README.md`.
    3. `~/dotfiles/install.sh` を実行. 以降はログインすると自動で起動する.
    4. ブラウザで `https://<この Mac の Tailscale 名>/<slug>/` を開いて確かめる（`slug` は設定ファイルで決めた名前）. 開けなければ、install.sh の `paper preview` の警告を見て直し、もう一度実行.
    - 1 で `No such file or directory` と出たら: `git -C ~/ghq/github.com/eumesy/research-env pull --ff-only`

### 手元の Mac

1. **常時起動の Mac につなぐ**: 先に[手動ステップ](#manual-steps)の「Tailscale にログイン」を済ませる.
    1. 常時起動の Mac の Orca: Settings → Remote hosts → Share this computer → Another device → Create link. リンクはパスワードと同じ扱い.
    2. 手元の Mac の Orca: Settings → Remote hosts → Add server にリンクを貼る.
2. **チャットのリンクを Orca の中で開く**: Settings → Browser & computer use → Link routing をオン.

### iPhone・iPad

1. **Tailscale につなぐ**: Tailscale のアプリを入れ、常時起動の Mac と同じアカウントでログイン.
2. **常時起動の Mac につなぐ**
    1. 常時起動の Mac の Orca: Settings → Mobile → Pair a phone で QR コードを出す.
    2. iPhone・iPad の Orca（アプリを入れておく）: Pair Desktop で QR コードを読み取る.
3. **チャットのリンクをブラウザで開く**: Settings → Browser → Open links を Phone browser にする. Orca の中では PDF が小さく、拡大できないため.

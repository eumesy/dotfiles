# dotfiles リポジトリの編集規約

## ドキュメント（README.md）

- Brewfile / install.sh の内容（パッケージ名・VS Code 拡張名など）を README に列挙しない。[`Brewfile`](Brewfile) のような相対リンクで実体ファイルを参照する。
  - 理由: 列挙は更新に追随せず腐る。single source of truth は各ファイル本体。
- README の読者は、この repo で Mac をセットアップし、設定を変えながら使う人とする。書くのは、その人が行う操作と、操作の判断に必要な方針・制約（Settings Sync の主従関係、Overleaf の push 凍結など）に限る。守らないと何が起こるかを示す短い理由は添えてよい。
  - それ以外の説明は、内容に応じて次の場所に書く。グローバル規約「ドキュメントも同時に更新する」も、利用者の操作や結果が変わらない編集ではこちらの更新で満たす。
    - 設計理由・内部の仕組み: 該当するコードのコメント。コメントを書けないファイル（APPS.tsv、JSON など）の分は、それを読み込む・配置するスクリプトのコメント。複数ファイルにまたがり 1 か所に収まらないものは専用の文書。
    - エージェントが守る作業ルール: この CLAUDE.md。
  - README から説明を外すときは、今も正しく保守に必要なものについて、要点が移し先にあることを確かめ、無ければ移してから外す。古い説明や重複は削除してよい。
  - MANUAL_STEPS.tsv の `how` 列と、それに続く操作の列には、README の他の節を読まなくても操作を終えられるように手順を書き切る。それ以外で、利用者に操作を求める案内から README の節を参照するときは、案内文と参照先を合わせて読めば操作を終えられるようにする。案内を足すときと、参照されている節の内容や見出しを変えるときに確かめる（見出しの不一致は pre-commit hook では検出されない）。
  - この規約に合わない既存の記述は、その節を編集するときに直す（別の作業のついでに全体を書き直さない）。
  - 理由: 手動ステップの `gh auth login` が「git」節を案内していたのに、その節には仕組みと Claude Code 向けの説明しか無く、手順が分からなかった（2026-12-28）。
- 例外的に README が一覧を持つのは、その一覧を SSOT から生成している場合に限る。install.sh 完了後の手動ステップは [`MANUAL_STEPS.tsv`](MANUAL_STEPS.tsv) が SSOT で、README の該当ブロックは [`scripts/gen-readme.sh`](scripts/gen-readme.sh) が生成し、install.sh の最後の案内（[`scripts/setup-steps.sh`](scripts/setup-steps.sh)）も同じ TSV を実行時に読む（手書きの列挙ではないので腐らない）。冒頭のアプリ一覧も同様に [`APPS.tsv`](APPS.tsv) から生成する。TSV を編集したら再生成し、README の `APPS` / `MANUAL_STEPS` の各 `BEGIN`〜`END` ブロックは手で編集しない（pre-commit hook が同期を検査する）。

## Brewfile

- パッケージを追加するときは、役割が分かる 1 行コメントを付ける（README で列挙しない代わりに、Brewfile 自体をカタログとして読めるようにする）。

## APPS.tsv

- GUI アプリを追加・削除したり、アプリの設定ファイルを repo に足したりしたら、APPS.tsv の該当行も更新する。
- ログイン時に起動するアプリは `login` 列で指定し、アプリごとの LaunchAgent は作らない。
- 編集したら `scripts/gen-readme.sh` で README の表を再生成する（pre-commit hook が同期を検査する）。
- コメント行を入れず、全行を同じ列数にする（空欄は `-`）。GitHub 上でも表として表示される。

## TERMINAL_APPEARANCE.conf

- 端末（Ghostty・cmux・iTerm・Rex）の見た目はこのファイルだけを編集する。`ghostty/config` の BEGIN〜END の間と、`iterm2/profiles.json` のフォント・色・透過は手で編集しない。
- 編集したら `scripts/terminal-appearance.py generate` で再生成する（pre-commit hook が同期を検査する）。

## install.sh

- 各ステップは再実行しても安全（冪等）に書く。既存ステップの書き方（`ln -sfn`、`mkdir -p`、存在チェック guard、`.bak` バックアップ）に合わせる。
- 編集したら `scripts/lint-install.sh` を実行して NG が無いことを確認する（pre-commit hook でも自動実行される。hook は install.sh 内の `git config core.hooksPath scripts/githooks` が有効化する）。
- lint は非冪等になりがちなパターンの検出であって証明ではない。ステップを追加・変更したら「2 回目の実行で何が起こるか」を必ず確認する。
- パッケージの追加は install.sh に `brew install` を直接書かず Brewfile に追加する。

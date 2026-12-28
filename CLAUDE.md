# dotfiles リポジトリの編集規約

## ドキュメント（README.md）

- Brewfile / install.sh の内容（パッケージ名・VS Code 拡張名など）を README に列挙しない。[`Brewfile`](Brewfile) のような相対リンクで実体ファイルを参照する。
  - 理由: 列挙は更新に追随せず腐る。single source of truth は各ファイル本体。
- README に書くのは、コードから読み取れない方針・手順（Settings Sync の主従関係、Overleaf の push 凍結など）に限る。
- 例外的に README が一覧を持つのは、その一覧を SSOT から生成している場合に限る。install.sh 完了後の手動ステップは [`MANUAL_STEPS.tsv`](MANUAL_STEPS.tsv) が SSOT で、README の該当ブロックは [`scripts/gen-readme.sh`](scripts/gen-readme.sh) が生成し、install.sh の完了メッセージは同じ TSV から実行時に描画する（手書きの列挙ではないので腐らない）。冒頭のアプリ一覧も同様に [`APPS.tsv`](APPS.tsv) から生成する。TSV を編集したら再生成し、README の `APPS` / `MANUAL_STEPS` の各 `BEGIN`〜`END` ブロックは手で編集しない（pre-commit hook が同期を検査する）。

## Brewfile

- パッケージを追加するときは、役割が分かる 1 行コメントを付ける（README で列挙しない代わりに、Brewfile 自体をカタログとして読めるようにする）。

## APPS.tsv

- GUI アプリを追加・削除したり、アプリの設定ファイルを repo に足したりしたら、APPS.tsv の該当行も更新する。
- ログイン時に起動するアプリは `login` 列で指定し、アプリごとの LaunchAgent は作らない。
- 編集したら `scripts/gen-readme.sh` で README の表を再生成する（pre-commit hook が同期を検査する）。
- コメント行を入れず、全行を同じ列数にする（空欄は `-`）。GitHub 上でも表として表示される。

## install.sh

- 各ステップは再実行しても安全（冪等）に書く。既存ステップの書き方（`ln -sfn`、`mkdir -p`、存在チェック guard、`.bak` バックアップ）に合わせる。
- 編集したら `scripts/lint-install.sh` を実行して NG が無いことを確認する（pre-commit hook でも自動実行される。hook は install.sh 内の `git config core.hooksPath scripts/githooks` が有効化する）。
- lint は非冪等になりがちなパターンの検出であって証明ではない。ステップを追加・変更したら「2 回目の実行で何が起こるか」を必ず確認する。
- パッケージの追加は install.sh に `brew install` を直接書かず Brewfile に追加する。

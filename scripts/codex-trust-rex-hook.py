#!/usr/bin/env python3
"""Rex が Codex に入れた SessionStart hook を、Codex の /hooks を開かずに承認する。

背景:
  Codex は、新しい hook や内容の変わった hook を、人が /hooks で承認するまで実行しない。
  承認すると、hook の内容のハッシュが ~/.codex/config.toml の hooks.state に記録される。
  config.toml には端末固有の設定が混在していて repo で管理できないので、端末ごとに記録する。

処理の流れ:
  1. `codex app-server` の hooks/list で、hook の一覧・ハッシュ・承認状態を得る（ハッシュは自分で計算しない）
  2. ~/.codex/hooks.json にある Rex の hook を選ぶ。承認済みなら何も書かずに終わる（冪等）。
     人が /hooks で無効にしていれば、無効のまま変えない
  3. 実行されるコマンドなど、下の EXPECTED_HOOK の項目がすべて一致することを確かめる。違えば承認せずに
     失敗する。Rex の更新でコマンドが変わったときに、確認なしで承認してしまわないため
  4. config/batchWrite でハッシュを記録し、もう一度 hooks/list で承認済みになったことを確かめる

  hooks.state への記録は公式ドキュメントに無い内部の形式（codex-cli 0.180.0 で実測）。将来の版で
  使えなくなったら、手順 4 の確認で失敗するので、Codex の /hooks で手動で承認する。

使い方:
  scripts/codex-trust-rex-hook.py   # install.sh が `rex skill setup --agent codex` の後に呼ぶ

依存: python3（標準ライブラリのみ）・codex（ログインは不要）
"""
import json
import os
import select
import subprocess
import sys
import time

# ---- CONFIG ----
# 自動で承認してよい hook。Rex の更新で変わったら、~/.codex/hooks.json の中身を確かめてから書き換える
# （書き換えるまでは、端末ごとに /hooks での手動の承認が要る）
EXPECTED_HOOK = {
    "source": "user",
    "eventName": "sessionStart",
    "handlerType": "command",
    "command": "/bin/sh -c 'rex __internal session-start --agent codex 2>/dev/null || true'",
}
REX_HOOK_MARKER = "rex __internal session-start"  # command にこれを含むものを Rex の hook とみなす
HOOKS_FILE = os.path.join(os.environ.get("CODEX_HOME") or os.path.expanduser("~/.codex"), "hooks.json")
RESPONSE_TIMEOUT = 20  # 秒。1 回の応答を待つ上限
# ----------------


class AppServer:
    """`codex app-server` と標準入出力（1 行 1 JSON）で通信する。"""

    def __init__(self):
        self.proc = subprocess.Popen(
            ["codex", "app-server"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL
        )
        self.buffer = b""
        self.last_id = 0

    def __enter__(self):
        return self

    def __exit__(self, *_):
        self.proc.terminate()
        try:
            self.proc.wait(5)
        except subprocess.TimeoutExpired:
            self.proc.kill()
            self.proc.wait()

    def send(self, message):
        self.proc.stdin.write(json.dumps(message).encode() + b"\n")
        self.proc.stdin.flush()

    def read_message(self, deadline):
        while b"\n" not in self.buffer:
            remaining = deadline - time.monotonic()
            if remaining <= 0 or not select.select([self.proc.stdout], [], [], remaining)[0]:
                raise RuntimeError("codex app-server did not respond in time")
            chunk = os.read(self.proc.stdout.fileno(), 65536)
            if not chunk:
                raise RuntimeError("codex app-server exited unexpectedly")
            self.buffer += chunk
        line, self.buffer = self.buffer.split(b"\n", 1)
        return json.loads(line)

    def call(self, method, params):
        self.last_id += 1
        self.send({"id": self.last_id, "method": method, "params": params})
        deadline = time.monotonic() + RESPONSE_TIMEOUT
        while True:
            message = self.read_message(deadline)
            if message.get("id") != self.last_id or "method" in message:
                continue  # 通知や、サーバー側からの要求
            if "error" in message:
                raise RuntimeError(f"{method} failed: {message['error'].get('message')}")
            return message["result"]


def find_rex_hook(server):
    # cwd に / を渡し、プロジェクト固有の hook が混ざらないようにする
    entries = server.call("hooks/list", {"cwds": ["/"]})["data"]
    matches = [
        hook
        for entry in entries
        for hook in entry["hooks"]
        if os.path.realpath(hook["sourcePath"]) == os.path.realpath(HOOKS_FILE)
        and REX_HOOK_MARKER in hook.get("command", "")
    ]
    if len(matches) != 1:
        raise RuntimeError(f"expected exactly one Rex hook in {HOOKS_FILE}, found {len(matches)}")
    return matches[0]


def main():
    with AppServer() as server:
        server.call("initialize", {"clientInfo": {"name": "dotfiles", "version": "1"}})
        server.send({"method": "initialized"})
        hook = find_rex_hook(server)
        if not hook["enabled"]:
            print("codex-trust-rex-hook: the Rex hook is disabled in /hooks. Left as is.")
            return
        if hook["trustStatus"] == "trusted":
            return
        if any(hook.get(key) != value for key, value in EXPECTED_HOOK.items()):
            raise RuntimeError(f"the Rex hook differs from the known one: {hook['command']}")
        state = {hook["key"]: {"trusted_hash": hook["currentHash"]}}
        server.call(
            "config/batchWrite",
            {"edits": [{"keyPath": "hooks.state", "mergeStrategy": "upsert", "value": state}]},
        )
        if find_rex_hook(server)["trustStatus"] != "trusted":
            raise RuntimeError("Codex did not accept the approval")
        print("codex-trust-rex-hook: approved the Rex hook")


if __name__ == "__main__":
    try:
        main()
    except (RuntimeError, OSError, ValueError, LookupError, TypeError, AttributeError) as error:
        sys.exit(f"codex-trust-rex-hook: {error}")

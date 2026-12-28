#!/usr/bin/env python3
"""TERMINAL_APPEARANCE.conf（端末共通の見た目の SSOT）を、各端末の設定に反映する。

使い方:
  scripts/terminal-appearance.py generate         # ghostty/config と iterm2/profiles.json を書き換える
  scripts/terminal-appearance.py check            # 同期していなければ非 0 で終了（ファイルは変更しない）
  scripts/terminal-appearance.py get KEY          # preset の値を 1 つ表示する
  scripts/terminal-appearance.py theme            # 配色だけを Ghostty のテーマ形式で表示する（Rex の取り込み用）
  scripts/terminal-appearance.py rex-theme-check  # stdin の Rex のテーマ一覧（JSON）で、ID が $1 のテーマが
                                                  # preset と同じ名前・配色なら 0、違えば 1、読めなければ 2

仕組み:
  - Ghostty と cmux: どちらも ghostty/config を読む。include（config-file）ではなくマーカー間への埋め込みに
    するのは、別ファイルにすると、install.sh を再実行するまで他の端末で symlink が足りなくなるため。
  - iTerm: Dynamic Profile の見た目のキーだけを差し替え、他のキーは残す。
  - Rex: 設定ファイルでは見た目を変えられないので、scripts/rex-appearance.sh がこのスクリプトから値を読んで反映する。

対象は、このスクリプトの 1 つ上のディレクトリにあるファイル。pre-commit hook は staged 版の一式を
一時ディレクトリに展開し、そこのこのスクリプトを実行して検査する。

依存: Python 3.9 以降の標準ライブラリのみ
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRESET = ROOT / "TERMINAL_APPEARANCE.conf"
GHOSTTY_CONFIG = ROOT / "ghostty/config"
ITERM_PROFILES = ROOT / "iterm2/profiles.json"
ITERM_GUID = "dotfiles-default-profile"
BEGIN = "# TERMINAL_APPEARANCE:BEGIN"
END = "# TERMINAL_APPEARANCE:END"

PALETTE_SIZE = 16
MAX_BLUR = 64  # iTerm の設定画面で選べる上限
COLOR_KEYS = ("background", "foreground", "cursor-color", "cursor-text",
              "selection-background", "selection-foreground")
GHOSTTY_KEYS = ("font-family", "font-size", "background-opacity", "background-blur")
PRESET_KEYS = GHOSTTY_KEYS + ("font-postscript-name", "theme-name") + COLOR_KEYS
ITERM_COLORS = {
    "Background Color": "background",
    "Foreground Color": "foreground",
    "Bold Color": "foreground",  # Ghostty と同じく、太字でも色を変えない
    "Cursor Color": "cursor-color",
    "Cursor Text Color": "cursor-text",
    "Selection Color": "selection-background",
    "Selected Text Color": "selection-foreground",
}
REX_COLORS = {
    "background": "background",
    "foreground": "foreground",
    "cursor": "cursor-color",
    "cursorText": "cursor-text",
    "selectionBackground": "selection-background",
    "selectionForeground": "selection-foreground",
}


def fail(message):
    sys.exit(f"terminal-appearance: {message}")


def load_preset():
    """(値の辞書, 16 色のリスト) を返す。書き間違いは黙って無視せず、ここで止める。"""
    values, palette = {}, {}
    for number, line in enumerate(PRESET.read_text(encoding="utf-8").splitlines(), 1):
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        key, separator, value = (part.strip() for part in line.partition("="))
        where = f"{PRESET.name}:{number}"
        if not separator or not value:
            fail(f"{where}: expected 'key = value'")
        target = values
        if key == "palette":
            index, _, value = (part.strip() for part in value.partition("="))
            if not index.isdecimal() or int(index) >= PALETTE_SIZE:
                fail(f"{where}: palette index must be 0-{PALETTE_SIZE - 1}")
            target, key = palette, int(index)
        elif key not in PRESET_KEYS:
            fail(f"{where}: unknown key '{key}'")
        if key in target:
            fail(f"{where}: duplicate '{key}'")
        if target is palette or key in COLOR_KEYS:
            if not re.fullmatch(r"#?[0-9a-fA-F]{6}", value):
                fail(f"{where}: color must be #rrggbb")
            value = "#" + value.lstrip("#").lower()
        target[key] = value

    missing = [k for k in PRESET_KEYS if k not in values]
    missing += [f"palette {i}" for i in range(PALETTE_SIZE) if i not in palette]
    if missing:
        fail(f"{PRESET.name}: missing {', '.join(missing)}")
    if "/" in values["theme-name"]:  # Rex に渡すファイル名になる
        fail(f"{PRESET.name}: theme-name must not contain '/'")
    for key, pattern in (("font-size", r"[1-9]\d*(\.\d+)?"), ("background-opacity", r"0(\.\d+)?|1(\.0+)?"),
                         ("background-blur", r"\d+")):
        if not re.fullmatch(pattern, values[key]):
            fail(f"{PRESET.name}: invalid {key} '{values[key]}'")
    if int(values["background-blur"]) > MAX_BLUR:
        fail(f"{PRESET.name}: background-blur must be 0-{MAX_BLUR}")
    return values, [palette[i] for i in range(PALETTE_SIZE)]


def theme_lines(values, palette):
    return ([f"palette = {i}={color}" for i, color in enumerate(palette)]
            + [f"{key} = {values[key]}" for key in COLOR_KEYS])


def render_ghostty(values, palette):
    lines = GHOSTTY_CONFIG.read_text(encoding="utf-8").splitlines()
    begins = [i for i, line in enumerate(lines) if line.startswith(BEGIN)]
    ends = [i for i, line in enumerate(lines) if line.startswith(END)]
    if len(begins) != 1 or len(ends) != 1 or begins[0] >= ends[0]:
        fail(f"{GHOSTTY_CONFIG.name}: need one BEGIN marker followed by one END marker")
    # マーカーの外に見た目の設定があると preset を黙って上書きするので、止める
    for i, line in enumerate(lines):
        key = line.partition("=")[0].strip()
        if not begins[0] < i < ends[0] and key in GHOSTTY_KEYS + COLOR_KEYS + ("palette", "theme"):
            fail(f"{GHOSTTY_CONFIG.name}:{i + 1}: set '{key}' in {PRESET.name} instead")
    block = [f"{key} = {values[key]}" for key in GHOSTTY_KEYS] + theme_lines(values, palette)
    return "\n".join(lines[:begins[0] + 1] + block + lines[ends[0]:]) + "\n"


def iterm_color(color):
    red, green, blue = (int(color[i:i + 2], 16) / 255 for i in (1, 3, 5))
    return {"Color Space": "sRGB", "Red Component": red, "Green Component": green,
            "Blue Component": blue, "Alpha Component": 1}


def render_iterm(values, palette):
    data = json.loads(ITERM_PROFILES.read_text(encoding="utf-8"))
    profiles = [p for p in data["Profiles"] if p.get("Guid") == ITERM_GUID]
    if len(profiles) != 1:
        fail(f"{ITERM_PROFILES.name}: expected exactly one profile with Guid {ITERM_GUID}")
    blur = int(values["background-blur"])
    profiles[0].update({
        "Normal Font": f"{values['font-postscript-name']} {values['font-size']}",
        "Use Non-ASCII Font": False,
        "Transparency": round(1 - float(values["background-opacity"]), 4),
        "Initial Use Transparency": True,
        # Ghostty と同じく、背景色の付いた文字（diff の色付き行など）は透過させない
        "Only The Default BG Color Uses Transparency": True,
        "Blur": blur > 0,
        "Blur Radius": blur,
        "Use Separate Colors for Light and Dark Mode": False,
        # 以下は、端末ごとの Default プロファイルの値を継承して preset の色が変わらないように固定する
        "Brighten Bold Text": False,
        "Use Selected Text Color": True,
        "Smart Cursor Color": False,
        "Minimum Contrast": 0,
        **{name: iterm_color(values[key]) for name, key in ITERM_COLORS.items()},
        **{f"Ansi {i} Color": iterm_color(color) for i, color in enumerate(palette)},
    })
    return json.dumps(data, ensure_ascii=False, indent=2) + "\n"


def rex_theme_matches(theme_id, themes, values, palette):
    def to_hex(color):
        return "#" + "".join(f"{round(color[c] * 255):02x}" for c in ("red", "green", "blue"))

    for theme in themes:
        if theme["id"] == theme_id:
            colors = theme["palette"]
            return (theme["name"] == values["theme-name"]
                    and [to_hex(c) for c in colors["ansi"]] == palette
                    and all(to_hex(colors[name]) == values[key] for name, key in REX_COLORS.items()))
    return False


def main(args):
    command = args[0] if args else ""
    if (command, len(args)) not in {("generate", 1), ("check", 1), ("get", 2), ("theme", 1), ("rex-theme-check", 2)}:
        print("usage: scripts/terminal-appearance.py generate|check|get KEY|theme|rex-theme-check ID", file=sys.stderr)
        return 2
    values, palette = load_preset()
    if command == "get":
        if args[1] not in values:
            fail(f"unknown key '{args[1]}'")
        print(values[args[1]])
    elif command == "theme":
        print("\n".join(theme_lines(values, palette)))
    elif command == "rex-theme-check":
        try:
            return 0 if rex_theme_matches(args[1], json.load(sys.stdin), values, palette) else 1
        except (ValueError, KeyError, TypeError) as error:  # Rex の内部形式なので、更新で変わりうる
            print(f"terminal-appearance: cannot read the Rex themes: {error!r}", file=sys.stderr)
            return 2
    else:
        # 片方だけ書き換わらないように、両方を作ってから書く
        outputs = {GHOSTTY_CONFIG: render_ghostty(values, palette), ITERM_PROFILES: render_iterm(values, palette)}
        stale = [path for path, text in outputs.items() if path.read_text(encoding="utf-8") != text]
        names = ", ".join(str(path.relative_to(ROOT)) for path in stale)
        if command == "check" and stale:
            fail(f"out of sync with {PRESET.name}: {names}. Run scripts/terminal-appearance.py generate")
        for path in stale:
            path.write_text(outputs[path], encoding="utf-8")
        print(f"updated: {names}" if stale else f"in sync with {PRESET.name}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

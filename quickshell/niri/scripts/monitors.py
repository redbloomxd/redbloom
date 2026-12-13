#!/usr/bin/env python3
"""Записывает текущую раскладку мониторов niri в ~/.config/niri/monitors.kdl.

Блоки output из config.kdl переносятся туда же, иначе они перебивали бы новые.
Если niri validate ругается, всё возвращается как было.
"""
import json, pathlib, re, subprocess, sys

DIR = pathlib.Path.home() / ".config/niri"
CFG, MON = DIR / "config.kdl", DIR / "monitors.kdl"
PRESETS = {
    "1280x720": '74.25 1280 1390 1430 1650 720 725 730 750 "+hsync" "+vsync"',
    "1366x768": '72.00 1366 1380 1436 1500 768 769 772 800 "+hsync" "+vsync"',
    "1440x900": '88.75 1440 1488 1520 1600 900 903 909 926 "+hsync" "-vsync"',
    "1600x900": '97.50 1600 1648 1680 1760 900 903 908 926 "+hsync" "-vsync"',
}


def blocks(text):
    """(имя, начало, конец) каждого незакомментированного блока output."""
    for m in re.finditer(r'^output[ \t]+"([^"]+)"[^\n{]*\{', text, re.M):
        depth, i = 1, m.end()
        while depth and i < len(text):
            depth += {"{": 1, "}": -1}.get(text[i], 0)
            i += 1
        yield m.group(1), m.start(), i


def render(o, old):
    name, log = o["name"], o["logical"]
    if not log:
        return f'output "{name}" {{\n    off\n}}'
    mode = o["modes"][o["current_mode"]]
    size = f'{mode["width"]}x{mode["height"]}'
    rate = f'{mode["refresh_rate"] / 1000:.3f}'
    if o.get("is_custom_mode") and size in PRESETS:
        line = f"modeline {PRESETS[size]}"
    elif o.get("is_custom_mode"):
        line = f'mode custom=true "{size}@{rate}"'
    else:
        line = f'mode "{size}@{rate}"'
    t = log["transform"].lower().replace("_", "-")
    lines = [line, f'scale {log["scale"]:g}', f'transform "{t}"', f'position x={log["x"]} y={log["y"]}']
    # ручные настройки, которых нет в окне (vrr, backdrop-color и т.п.), не теряем
    for l in old.splitlines()[1:-1]:
        if l.strip() and l.split()[0] not in ("mode", "modeline", "scale", "transform", "position", "off"):
            lines.append(l.strip())
    return f'output "{name}" {{\n' + "".join(f"    {l}\n" for l in lines) + "}"


def main():
    outputs = json.loads(subprocess.check_output(["niri", "msg", "--json", "outputs"]))
    cfg = CFG.read_text()
    mon = MON.read_text() if MON.exists() else None

    saved = {}
    for src in (mon or "", cfg):
        for name, a, b in blocks(src):
            saved.setdefault(name, src[a:b])
    for name, o in outputs.items():
        if not name.startswith("Virtual-"):
            saved[name] = render(o, saved.get(name, ""))

    new_cfg = cfg
    for _, a, b in reversed(list(blocks(cfg))):
        new_cfg = new_cfg[:a] + new_cfg[b:].lstrip("\n")
    if 'include "monitors.kdl"' not in new_cfg:
        new_cfg = new_cfg.rstrip("\n") + '\n\ninclude "monitors.kdl"\n'

    MON.write_text("// Пишется окном настроек (раздел «Мониторы»)\n" + "\n".join(saved[n] + "\n" for n in sorted(saved)))
    CFG.write_text(new_cfg)
    check = subprocess.run(["niri", "validate"], capture_output=True, text=True)
    if check.returncode:
        CFG.write_text(cfg)
        MON.write_text(mon) if mon is not None else MON.unlink()
        sys.exit(print("niri validate: " + check.stderr.strip()[-300:]))
    print("ok")


main()

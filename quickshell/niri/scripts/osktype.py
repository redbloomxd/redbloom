#!/usr/bin/env python3
"""Виртуальная клавиатура через /dev/uinput для экранной клавы. Команды по строке в stdin:
  k <код> <моды>    нажать клавишу в текущей раскладке (моды: s shift, c ctrl, - без них)
  u <код> <моды>    то же, но в раскладке US (символы и шорткаты)
  t <текст>         вставить текст через буфер обмена (эмодзи)
"""
import fcntl
import json
import os
import struct
import subprocess
import sys
import time

UI_SET_EVBIT, UI_SET_KEYBIT = 0x40045564, 0x40045565
UI_DEV_SETUP, UI_DEV_CREATE = 0x405C5503, 0x5501
EVENT = struct.Struct("llHHi")
CTRL, SHIFT, V = 29, 42, 47

fd = os.open("/dev/uinput", os.O_WRONLY)
fcntl.ioctl(fd, UI_SET_EVBIT, 1)
for code in range(1, 128):
    fcntl.ioctl(fd, UI_SET_KEYBIT, code)
fcntl.ioctl(fd, UI_DEV_SETUP, struct.pack("HHHH80sI", 3, 0x1209, 0x0001, 1, b"niri-osk", 0))
fcntl.ioctl(fd, UI_DEV_CREATE)


def emit(code, value):
    os.write(fd, EVENT.pack(0, 0, 1, code, value) + EVENT.pack(0, 0, 0, 0, 0))


def tap(code, mods):
    held = [m for flag, m in (("c", CTRL), ("s", SHIFT)) if flag in mods]
    for m in held:
        emit(m, 1)
    emit(code, 1)
    emit(code, 0)
    for m in reversed(held):
        emit(m, 0)


def niri(*args):
    return subprocess.run(["niri", "msg", *args], capture_output=True, text=True, timeout=3).stdout


def tap_us(code, mods):
    idx = json.loads(niri("-j", "keyboard-layouts"))["current_idx"]
    if idx:
        niri("action", "switch-layout", "0")
        time.sleep(0.03)
    tap(code, mods)
    if idx:
        time.sleep(0.03)
        niri("action", "switch-layout", str(idx))


def paste(text):
    subprocess.run(["wl-copy", "--", text], timeout=3)
    window = json.loads(niri("-j", "focused-window") or "null") or {}
    app = (window.get("app_id") or "").lower()
    terminal = any(t in app for t in ("ghostty", "kitty", "foot", "alacritty", "wezterm", "ptyxis", "konsole"))
    tap_us(V, "cs" if terminal else "c")


for line in sys.stdin:
    try:
        cmd, rest = line.rstrip("\n").split(" ", 1)
        if cmd == "t":
            paste(rest)
        else:
            code, mods = rest.split()
            (tap if cmd == "k" else tap_us)(int(code), mods)
    except Exception as e:
        print(e, file=sys.stderr, flush=True)

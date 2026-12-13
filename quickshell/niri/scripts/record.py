#!/usr/bin/env python3
"""Запись экрана через wf-recorder.

  record.py <o> <file> [--crop x,y,w,h] [--audio] [--fps N]

--crop задаётся в логических пикселях выхода (как мышь в шелле).
<o> = all — все мониторы: пишутся параллельно, после остановки склеиваются в один файл.
Остановка: SIGINT/SIGTERM — файл корректно закрывается.
В stdout: "started", затем "saved <file>" либо "error <текст>".
"""
import argparse
import json
import os
import signal
import subprocess
import sys
import time

ap = argparse.ArgumentParser()
ap.add_argument("output")
ap.add_argument("file")
ap.add_argument("--crop")
ap.add_argument("--audio", action="store_true")
ap.add_argument("--fps", type=int, default=60)
a = ap.parse_args()


def say(*s):
    print(*s, flush=True)


cmd = ["wf-recorder", "-y", "-D", "-r", str(a.fps), "-c", "h264_nvenc", "-x", "yuv420p",
       "-p", "preset=p4", "-p", "b=18000000", "-f", a.file]

outs = {}
if a.output == "all":
    try:
        data = json.loads(subprocess.check_output(["niri", "msg", "--json", "outputs"]))
        outs = {n: o["logical"] for n, o in data.items() if o["logical"]}
        if not outs:
            raise ValueError("нет включённых мониторов")
    except Exception as e:  # noqa: BLE001
        say("error", f"мониторы: {e}")
        sys.exit(1)

if a.crop:
    try:
        x, y, w, h = [float(v) for v in a.crop.split(",")]
        out = json.loads(subprocess.check_output(["niri", "msg", "--json", "outputs"]))[a.output]["logical"]
        w, h = int(min(w, out["width"] - x)) // 2 * 2, int(min(h, out["height"] - y)) // 2 * 2
        if w < 16 or h < 16:
            raise ValueError("область слишком маленькая")
        cmd += ["-g", f"{out['x'] + int(x)},{out['y'] + int(y)} {w}x{h}"]
    except Exception as e:  # noqa: BLE001
        say("error", f"область: {e}")
        sys.exit(1)
elif not outs:
    cmd += ["-o", a.output]

audio = []
if a.audio:
    try:
        sink = subprocess.check_output(["pactl", "get-default-sink"], text=True).strip()
        audio = [f"--audio={sink}.monitor", "-C", "aac"]
    except Exception:  # noqa: BLE001
        pass  # без звука лучше, чем без записи

os.makedirs(os.path.dirname(os.path.abspath(a.file)), exist_ok=True)
log = open(os.path.expanduser("~/.cache/niri-record.log"), "w")

if outs:
    base = os.path.splitext(a.file)[0]
    parts = [f"{base}.{n}.mp4" for n in outs]
    cmds = []
    for i, (name, part) in enumerate(zip(outs, parts)):
        c = list(cmd)
        c[c.index("-f") + 1] = part
        cmds.append(c + ["-o", name] + (audio if i == 0 else []))   # звук только в одном потоке
else:
    parts, cmds = [a.file], [cmd + audio]

children = [subprocess.Popen(c, stdin=subprocess.DEVNULL, stdout=log, stderr=log) for c in cmds]
stopping = False


def on_stop(*_):
    global stopping
    if not stopping:
        stopping = True
        for child in children:
            child.send_signal(signal.SIGINT)


for s in (signal.SIGINT, signal.SIGTERM, signal.SIGHUP):
    signal.signal(s, on_stop)

t0, started, deadline = time.time(), False, None
while any(c.poll() is None for c in children):
    time.sleep(0.1)
    if not stopping and any(c.poll() is not None for c in children):
        for c in children:          # один из рекордеров упал — останавливаем остальные
            c.send_signal(signal.SIGINT)
        deadline = deadline or time.time() + 12
    if not started and time.time() - t0 > 1.5:
        started = True
        say("started", a.file)
    if stopping:
        deadline = deadline or time.time() + 12
    if deadline and time.time() > deadline:
        for c in children:
            c.kill()


def good(path):
    return os.path.exists(path) and os.path.getsize(path) > 1024


ok = all(good(p) for p in parts) and (stopping or all(c.returncode == 0 for c in children))


def stitch():
    """Склеить записи мониторов так же, как они расположены в niri."""
    x0 = min(o["x"] for o in outs.values())
    y0 = min(o["y"] for o in outs.values())
    w = (max(o["x"] + o["width"] for o in outs.values()) - x0 + 1) // 2 * 2
    h = (max(o["y"] + o["height"] for o in outs.values()) - y0 + 1) // 2 * 2
    inputs, chains, layout = [], [], []
    for i, (part, o) in enumerate(zip(parts, outs.values())):
        inputs += ["-i", part]
        # pad на первом входе задаёт чёрный холст, остальные накладываются поверх
        chains.append(f"[{i}:v]scale={o['width']}:{o['height']},setsar=1[v{i}]")
        layout.append((o["x"] - x0, o["y"] - y0))
    chains.append(f"color=black:s={w}x{h}:r={a.fps}[bg]")
    last = "bg"
    for i, (x, y) in enumerate(layout):
        # shortest на первом наложении: фон бесконечный, длину задаёт запись
        chains.append(f"[{last}][v{i}]overlay={x}:{y}{':shortest=1' if i == 0 else ''}[o{i}]")
        last = f"o{i}"
    fit = "scale='min(4096,iw)':-2," if w > 4096 else ""   # предел h264_nvenc
    chains.append(f"[{last}]{fit}format=yuv420p[out]")
    return subprocess.call(
        ["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", *inputs,
         "-filter_complex", ";".join(chains), "-map", "[out]", "-map", "0:a?",
         "-c:v", "h264_nvenc", "-preset", "p4", "-b:v", "24M", "-c:a", "copy",
         "-movflags", "+faststart", a.file],
        stdin=subprocess.DEVNULL, stdout=log, stderr=log) == 0


if ok and outs:
    say("processing")
    if stitch() and good(a.file):
        for p in parts:
            os.remove(p)
    else:
        say("error", f"не удалось склеить, мониторы сохранены отдельно: {base}.*.mp4")
        sys.exit(1)

if ok and good(a.file):
    say("saved", a.file)
else:
    say("error", "запись не получилась (лог: ~/.cache/niri-record.log)")
    sys.exit(1)

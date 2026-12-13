#!/usr/bin/env python3
"""Запись экрана через wf-recorder.

  record.py <o> <file> [--crop x,y,w,h] [--audio] [--fps N]

--crop задаётся в логических пикселях выхода (как мышь в шелле).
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
else:
    cmd += ["-o", a.output]

if a.audio:
    try:
        sink = subprocess.check_output(["pactl", "get-default-sink"], text=True).strip()
        cmd += [f"--audio={sink}.monitor", "-C", "aac"]
    except Exception:  # noqa: BLE001
        pass  # без звука лучше, чем без записи

os.makedirs(os.path.dirname(os.path.abspath(a.file)), exist_ok=True)
log = open(os.path.expanduser("~/.cache/niri-record.log"), "w")
child = subprocess.Popen(cmd, stdin=subprocess.DEVNULL, stdout=log, stderr=log)
stopping = False


def on_stop(*_):
    global stopping
    if not stopping:
        stopping = True
        child.send_signal(signal.SIGINT)


for s in (signal.SIGINT, signal.SIGTERM, signal.SIGHUP):
    signal.signal(s, on_stop)

t0, started, deadline = time.time(), False, None
while child.poll() is None:
    time.sleep(0.1)
    if not started and time.time() - t0 > 1.5:
        started = True
        say("started", a.file)
    if stopping:
        deadline = deadline or time.time() + 12
        if time.time() > deadline:
            child.kill()

if os.path.exists(a.file) and os.path.getsize(a.file) > 1024 and (stopping or child.returncode == 0):
    say("saved", a.file)
else:
    say("error", "запись не получилась (лог: ~/.cache/niri-record.log)")
    sys.exit(1)

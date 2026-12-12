#!/usr/bin/env python3
"""Запись экрана без сторонних рекордеров.

niri отдаёт экран по D-Bus (org.gnome.Mutter.ScreenCast) как PipeWire-поток,
дальше GStreamer кодирует его (NVENC, если нет — VP8) в файл.

  record.py <output> <file> [--crop x,y,w,h] [--audio] [--fps N]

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

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib  # noqa: E402
try:
    gi.require_version("GLibUnix", "2.0")
    from gi.repository import GLibUnix  # noqa: E402
except Exception:  # noqa: BLE001
    GLibUnix = None

ap = argparse.ArgumentParser()
ap.add_argument("output")
ap.add_argument("file")
ap.add_argument("--crop")
ap.add_argument("--audio", action="store_true")
ap.add_argument("--fps", type=int, default=60)
a = ap.parse_args()


def say(*s):
    print(*s, flush=True)


def fail(msg):
    say("error", msg)
    sys.exit(1)


even = lambda v: int(v) // 2 * 2  # noqa: E731

# ---------- область (логические -> физические пиксели) ----------
crop = None
if a.crop:
    try:
        x, y, w, h = [float(v) for v in a.crop.split(",")]
        info = json.loads(subprocess.check_output(["niri", "msg", "--json", "outputs"]))[a.output]
        m = info["modes"][info["current_mode"]]
        k = m["width"] / info["logical"]["width"]
        l, t = even(round(x * k)), even(round(y * k))
        cw, ch = even(round(w * k)), even(round(h * k))
        cw, ch = min(cw, m["width"] - l), min(ch, m["height"] - t)
        cw, ch = even(cw), even(ch)
        if cw < 16 or ch < 16:
            fail("область слишком маленькая")
        crop = (l, t, m["width"] - l - cw, m["height"] - t - ch)
    except Exception as e:  # noqa: BLE001
        fail(f"область: {e}")

# ---------- сессия ScreenCast ----------
SC = "org.gnome.Mutter.ScreenCast"
try:
    bus = Gio.bus_get_sync(Gio.BusType.SESSION)

    def call(path, iface, method, params, reply):
        return bus.call_sync(SC, path, iface, method, params, GLib.VariantType(reply),
                             Gio.DBusCallFlags.NONE, 5000, None)

    session = call("/org/gnome/Mutter/ScreenCast", SC, "CreateSession",
                   GLib.Variant("(a{sv})", ({},)), "(o)")[0]
    stream = call(session, SC + ".Session", "RecordMonitor",
                  GLib.Variant("(sa{sv})", (a.output, {"cursor-mode": GLib.Variant("u", 1)})), "(o)")[0]
except Exception as e:  # noqa: BLE001
    fail(f"ScreenCast недоступен: {e}")

loop = GLib.MainLoop()
node = {}


def on_added(_c, _s, _p, _i, _n, params, _d):
    node["id"] = params[0]
    loop.quit()


bus.signal_subscribe(SC, SC + ".Stream", "PipeWireStreamAdded", stream, None,
                     Gio.DBusSignalFlags.NONE, on_added, None)
# таймаут ожидания потока: срабатывает только если поток так и не появился
GLib.timeout_add(6000, lambda: (loop.quit() if "id" not in node else None, False)[1])
try:
    call(session, SC + ".Session", "Start", None, "()")
except Exception as e:  # noqa: BLE001
    fail(f"не удалось начать захват: {e}")
loop.run()
if "id" not in node:
    fail("niri не отдал поток экрана")


def stop_session():
    try:
        call(session, SC + ".Session", "Stop", None, "()")
    except Exception:  # noqa: BLE001
        pass


# ---------- пайплайн ----------
os.makedirs(os.path.dirname(os.path.abspath(a.file)), exist_ok=True)


def pipeline(encoder, mux, audio_enc, gl_direct):
    # niri отдаёт кадры только как DMA-BUF: забираем их через GL.
    # Без обрезки отдаём GL-память прямо в NVENC (быстрее), с обрезкой/без NVENC — через обычную память.
    p = ["gst-launch-1.0", "-e",
         "pipewiresrc", f"path={node['id']}", "do-timestamp=true", "keepalive-time=100",
         "!", "queue", "!", "glupload", "!", "glcolorconvert"]
    if gl_direct:
        p += ["!", "videorate", "!", f"video/x-raw(memory:GLMemory),framerate={a.fps}/1"]
    else:
        p += ["!", "gldownload", "!", "videoconvert", "!", "videorate", "!", f"video/x-raw,framerate={a.fps}/1"]
        if crop:
            p += ["!", "videocrop", f"left={crop[0]}", f"top={crop[1]}", f"right={crop[2]}", f"bottom={crop[3]}"]
    p += ["!", "queue", "!", *encoder, "!", "queue", "!", "mux.",
          mux, "name=mux", "!", "filesink", f"location={a.file}"]
    if a.audio:
        try:
            sink = subprocess.check_output(["pactl", "get-default-sink"], text=True).strip()
            p += ["pulsesrc", f"device={sink}.monitor", "!", "queue", "!", "audioconvert", "!",
                  "audioresample", "!", *audio_enc, "!", "queue", "!", "mux."]
        except Exception:  # noqa: BLE001
            pass  # без звука лучше, чем без записи
    return p


# NVENC -> иначе VP8/WebM (на случай, если нет карты NVIDIA)
use_nvenc = subprocess.call(["gst-inspect-1.0", "nvh264enc"], stdout=subprocess.DEVNULL,
                            stderr=subprocess.DEVNULL) == 0
if use_nvenc:
    cmd = pipeline(["nvh264enc", "preset=p4", "bitrate=18000", "gop-size=120", "!", "h264parse"],
                   "mp4mux", ["fdkaacenc", "bitrate=160000", "!", "aacparse"], gl_direct=not crop and not a.audio)  # GL->NVENC напрямую виснет вместе со звуком
else:
    a.file = os.path.splitext(a.file)[0] + ".webm"
    cmd = pipeline(["vp8enc", "deadline=1", "cpu-used=8", "target-bitrate=8000000", "threads=4"],
                   "webmmux", ["opusenc"], gl_direct=False)

log = open(os.path.expanduser("~/.cache/niri-record.log"), "w")
child = subprocess.Popen(cmd, stdout=log, stderr=log)
stopping = {"v": False}


def on_exit(_pid, status):
    ok = os.path.exists(a.file) and os.path.getsize(a.file) > 1024
    stop_session()
    if ok and (stopping["v"] or status == 0):
        say("saved", a.file)
        code = 0
    else:
        say("error", "запись не получилась (лог: ~/.cache/niri-record.log)")
        code = 1
    log.close()
    loop.quit()
    sys.exit(code)


def on_stop():
    if stopping["v"]:
        return GLib.SOURCE_CONTINUE
    stopping["v"] = True
    child.send_signal(signal.SIGINT)  # gst-launch -e: дописать файл (EOS)
    GLib.timeout_add(12000, lambda: (child.kill(), False)[1])
    return GLib.SOURCE_CONTINUE


GLib.child_watch_add(GLib.PRIORITY_DEFAULT, child.pid, on_exit)
for s in (signal.SIGINT, signal.SIGTERM, signal.SIGHUP):
    (getattr(GLibUnix, 'signal_add', None) or GLib.unix_signal_add)(GLib.PRIORITY_DEFAULT, s, on_stop)
# «started» — если за 1.5 с пайплайн не упал
GLib.timeout_add(1500, lambda: (say("started", a.file) if child.poll() is None else None, False)[1])
loop.run()

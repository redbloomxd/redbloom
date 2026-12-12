#!/usr/bin/env python3
"""Печатает уровень системного звука (0..1) ~30 раз в секунду с автоподстройкой громкости.
Используется вращением иконок «под музыку»: parec снимает монитор вывода по умолчанию."""
import array, math, signal, subprocess, sys

RATE = 8000
CHUNK = RATE // 30  # ~33 мс звука

proc = subprocess.Popen(
    ["parec", "-d", "@DEFAULT_MONITOR@", "--format=s16le", f"--rate={RATE}",
     "--channels=1", "--latency-msec=20"],
    stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)


def stop(*_):
    try:
        proc.terminate()
    except Exception:
        pass
    sys.exit(0)


for s in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
    signal.signal(s, stop)

peak = 0.02
try:
    while True:
        buf = proc.stdout.read(CHUNK * 2)
        if len(buf) < CHUNK * 2:
            break
        a = array.array("h")
        a.frombytes(buf)
        lv = math.sqrt(sum(x * x for x in a) / len(a)) / 32768
        peak = max(0.02, peak * 0.998, lv)            # медленно «забывает» громкие места
        v = max(0.0, (lv - 0.004) / (peak - 0.004))   # гейт на тишину + нормализация
        sys.stdout.write(f"{min(1.0, v) ** 1.5:.3f}\n")
        sys.stdout.flush()
except (BrokenPipeError, KeyboardInterrupt):
    pass
finally:
    try:
        proc.terminate()
    except Exception:
        pass

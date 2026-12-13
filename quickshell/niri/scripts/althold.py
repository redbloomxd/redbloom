#!/usr/bin/env python3
"""Печатает "hold", когда Alt+Shift держат дольше HOLD секунд.

Читает /dev/input (нужна группа input). Следит только за Alt и Shift; любая другая
клавиша просто отменяет удержание. Нажатия никуда не записываются.
"""
import glob
import os
import select
import struct
import sys
import time

HOLD = 0.45
EVENT = struct.Struct("llHHi")  # struct input_event
EV_KEY = 1
ALT = {56, 100}
SHIFT = {42, 54}


def main():
    fds, down = {}, set()
    deadline, scanned = None, 0.0
    while True:
        now = time.monotonic()
        if now - scanned > 3:  # подхватываем переподключённые клавиатуры
            scanned = now
            for path in glob.glob("/dev/input/event*"):
                if path not in fds.values():
                    try:
                        fds[os.open(path, os.O_RDONLY | os.O_NONBLOCK)] = path
                    except OSError:
                        pass
        wait = 3.0 if deadline is None else max(0.0, deadline - now)
        ready = select.select(list(fds), [], [], wait)[0]
        for fd in ready:
            try:
                data = os.read(fd, EVENT.size * 64)
            except OSError:  # устройство отключили
                os.close(fd)
                del fds[fd]
                down.clear()
                deadline = None
                continue
            for _, _, kind, code, value in EVENT.iter_unpack(data):
                if kind != EV_KEY or value == 2:
                    continue
                if code not in ALT | SHIFT:
                    deadline = None
                    continue
                if value:
                    down.add(code)
                    if down & ALT and down & SHIFT:
                        deadline = time.monotonic() + HOLD
                else:
                    down.discard(code)
                    deadline = None
        if deadline is not None and time.monotonic() >= deadline:
            deadline = None
            print("hold", flush=True)


try:
    main()
except (BrokenPipeError, KeyboardInterrupt):
    sys.exit(0)

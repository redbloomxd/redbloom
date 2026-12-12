#!/usr/bin/env python3
"""Список процессов для диспетчера задач: одна JSON-строка каждые 2 секунды."""
import json
import os
import sys
import time

PAGE = os.sysconf("SC_PAGE_SIZE")
HZ = os.sysconf("SC_CLK_TCK")
NCPU = os.cpu_count() or 1
UID = os.getuid()
ME = os.getpid()
INTERPRETERS = ("python", "python3", "sh", "bash", "node")


def read(path):
    with open(path, "rb") as f:
        return f.read().decode("utf-8", "replace")


def proc_name(pid, comm):
    args = [a for a in read(f"/proc/{pid}/cmdline").split("\0") if a]
    if not args:
        return comm
    name = comm
    base = os.path.basename(args[0].split(" ")[0])
    if base.startswith(comm):
        name = base
    # для скриптов показываем имя скрипта, а не интерпретатора
    if name in INTERPRETERS and len(args) > 1 and not args[1].startswith("-") and "/" in args[1]:
        name = os.path.basename(args[1])
    return name


def scan():
    out = {}
    for d in os.listdir("/proc"):
        if not d.isdigit() or int(d) == ME:
            continue
        try:
            stat = read(f"/proc/{d}/stat")
            comm = stat[stat.index("(") + 1:stat.rindex(")")]
            rest = stat[stat.rindex(")") + 2:].split()
            ticks = int(rest[11]) + int(rest[12])
            statm = read(f"/proc/{d}/statm").split()
            mem = max(0, int(statm[1]) - int(statm[2])) * PAGE  # без разделяемой памяти
            if mem == 0 and int(statm[1]) == 0:
                continue  # потоки ядра
            own = os.stat(f"/proc/{d}").st_uid == UID
            out[int(d)] = (proc_name(d, comm), ticks, mem, own, rest[19])
        except (OSError, ValueError, IndexError):
            continue  # процесс уже завершился
    return out


def meminfo():
    m = {}
    for line in read("/proc/meminfo").splitlines():
        k, v = line.split(":")
        m[k] = int(v.split()[0]) * 1024
    return m


def main():
    prev, t0, delay = scan(), time.monotonic(), 0.4
    while True:
        time.sleep(delay)
        delay = 2
        cur, t1 = scan(), time.monotonic()
        groups = {}
        for pid, (name, ticks, mem, own, start) in cur.items():
            old = prev.get(pid)
            used = ticks - old[1] if old and old[4] == start else 0
            cpu = 100 * used / HZ / (t1 - t0) / NCPU
            key = f"{name}|{int(own)}"
            g = groups.setdefault(key, {"key": key, "name": name, "own": own, "cpu": 0, "mem": 0, "count": 0, "pids": []})
            g["cpu"] += cpu
            g["mem"] += mem
            g["count"] += 1
            g["pids"].append(pid)
        for g in groups.values():
            g["pids"] = " ".join(map(str, g["pids"]))
        m = meminfo()
        print(json.dumps({
            "memTotal": m["MemTotal"],
            "memUsed": m["MemTotal"] - m["MemAvailable"],
            "swapTotal": m["SwapTotal"],
            "swapUsed": m["SwapTotal"] - m["SwapFree"],
            "procs": list(groups.values()),
        }), flush=True)
        prev, t0 = cur, t1


try:
    main()
except (BrokenPipeError, KeyboardInterrupt):
    sys.exit(0)

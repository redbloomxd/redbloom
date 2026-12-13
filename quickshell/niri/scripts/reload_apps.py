#!/usr/bin/env python3
"""Перезапускает открытые приложения, если их тема изменилась, и возвращает окна на место.
--dry: только показать. --now <app>: перезапустить сразу (для проверки)."""
import fcntl, glob, hashlib, json, os, signal, subprocess, sys, threading, time

home = os.path.expanduser("~")
cache = home + "/.cache/"
state_file = cache + "niri-theme-applied.json"
dry = "--dry" in sys.argv
now = sys.argv[sys.argv.index("--now") + 1] if "--now" in sys.argv else None

# при запуске не из сессии niri переменных нет: находим сами, иначе приложение закроется и не откроется
os.environ.setdefault("XDG_RUNTIME_DIR", "/run/user/%d" % os.getuid())
os.environ.setdefault("DBUS_SESSION_BUS_ADDRESS", "unix:path=%s/bus" % os.environ["XDG_RUNTIME_DIR"])
socks = glob.glob(os.environ["XDG_RUNTIME_DIR"] + "/niri.*.sock")
if socks:
    os.environ.setdefault("NIRI_SOCKET", max(socks, key=os.path.getmtime))

def digest(*patterns):
    h = hashlib.sha1()
    for pat in patterns:
        for p in sorted(glob.glob(home + pat)):
            h.update(open(p, "rb").read())
    return h.hexdigest()

def out(*cmd):
    return subprocess.run(cmd, capture_output=True, text=True, timeout=10).stdout

def spawn(*cmd):
    subprocess.run(["niri", "msg", "action", "spawn", "--", *cmd], timeout=10)

def wait(cond, sec):
    end = time.time() + sec
    while time.time() < end:
        if cond():
            return True
        time.sleep(0.05)
    return False

def firefox_pids():
    found = {}
    for pid in filter(str.isdigit, os.listdir("/proc")):
        try:
            if os.stat("/proc/" + pid).st_uid == os.getuid() and open("/proc/%s/comm" % pid).read().strip() == "firefox":
                found[int(pid)] = int(open("/proc/%s/stat" % pid).read().rsplit(")", 1)[1].split()[1])
        except OSError:
            pass
    return [p for p, parent in found.items() if parent not in found]  # только главный процесс

def firefox():
    pids = firefox_pids()
    if not pids:
        return
    for p in pids:
        os.kill(p, signal.SIGTERM)
    if wait(lambda: not firefox_pids(), 20):
        spawn("firefox")

def spotify_running():
    return "com.spotify.Client" in out("flatpak", "ps", "--columns=application")

MPRIS = ["org.mpris.MediaPlayer2.spotify", "/org/mpris/MediaPlayer2", "org.mpris.MediaPlayer2.Player"]

def playing():
    return "Playing" in out("busctl", "--user", "get-property", *MPRIS, "PlaybackStatus")

def spotify():
    if not spotify_running():
        return
    was = playing()
    subprocess.run(["flatpak", "kill", "com.spotify.Client"], timeout=10)
    if not wait(lambda: not spotify_running(), 10):
        return
    spawn("flatpak", "run", "com.spotify.Client")
    if was and wait(lambda: "Paused" in out("busctl", "--user", "get-property", *MPRIS, "PlaybackStatus"), 30):
        time.sleep(1.5)
        out("busctl", "--user", "call", *MPRIS, "Play")

def nautilus():
    windows = json.loads(out("niri", "msg", "-j", "windows"))
    if any(w["app_id"] == "org.gnome.Nautilus" for w in windows):
        subprocess.run(["nautilus", "-q"], timeout=10)
        wait(lambda: subprocess.run(["pgrep", "-x", "nautilus"], capture_output=True).returncode != 0, 3)
        spawn("nautilus")

APPS = {
    "firefox": (firefox, ["/.config/mozilla/firefox/*/chrome/user*.css", "/.mozilla/firefox/*/chrome/user*.css"]),
    "spotify": (spotify, ["/.config/spicetify/Themes/MaterialYou/*"]),
    "nautilus": (nautilus, ["/.config/gtk-4.0/gtk.css"]),
}

# ---------- возврат окон на место ----------

def query(what):
    return json.loads(out("niri", "msg", "-j", what))

def action(*args):
    subprocess.run(["niri", "msg", "action", *map(str, args)], capture_output=True, timeout=10)

def app_of(window):
    app_id = (window["app_id"] or "").lower()
    return next((a for a in APPS if a in app_id), None)

def find(window_id):
    return next((w for w in query("windows") if w["id"] == window_id), None)

def snapshot(names):
    spaces = {w["id"]: w for w in query("workspaces")}
    windows = query("windows")
    saved = [dict(w, ws=spaces[w["workspace_id"]]) for w in windows
             if app_of(w) in names and w["workspace_id"] in spaces]
    focused = next((w["id"] for w in windows if w["is_focused"]), None)
    return saved, {w["id"] for w in windows}, focused

def move_to_workspace(window_id, ws, remap):
    action("move-window-to-monitor", "--id", window_id, ws["output"])
    spaces = [w for w in query("workspaces") if w["output"] == ws["output"]]
    target = next((w for w in spaces if w["id"] == remap.get(ws["id"], ws["id"])), None)
    if target:
        action("move-window-to-workspace", "--window-id", window_id, "--focus", "false", target["idx"])
        return
    # стол опустел и niri его удалил: берём пустой нижний и ставим на старое место
    last = max(w["idx"] for w in spaces)
    action("move-window-to-workspace", "--window-id", window_id, "--focus", "false", last)
    window = find(window_id)
    if window:
        remap[ws["id"]] = window["workspace_id"]
        idx = next((w["idx"] for w in query("workspaces") if w["id"] == window["workspace_id"]), last)
        action("move-workspace-to-index", "--reference", idx, ws["idx"])

def place(window_id, old, remap):
    move_to_workspace(window_id, old["ws"], remap)
    width, height = old["layout"]["window_size"]
    if old["is_floating"]:
        action("move-window-to-floating", "--id", window_id)
    else:
        action("move-window-to-tiling", "--id", window_id)
    action("set-window-width", "--id", window_id, width)
    pos = old["layout"]["tile_pos_in_workspace_view"]
    if old["is_floating"] and pos:
        action("set-window-height", "--id", window_id, height)
        action("move-floating-window", "--id", window_id, "-x", int(pos[0]), "-y", int(pos[1]))
        window = find(window_id)
        real = window and window["layout"]["tile_pos_in_workspace_view"]
        if real:  # поправка на панель: координаты считаются от рабочей области
            action("move-floating-window", "--id", window_id,
                   "-x", "%+d" % (pos[0] - real[0]), "-y", "%+d" % (pos[1] - real[1]))

def restore(saved, old_ids, focused, timeout=25):
    pending = {}
    for w in saved:
        pending.setdefault(app_of(w), []).append(w)
    placed, seen, remap = [], {}, {}
    end = time.time() + timeout
    while pending and time.time() < end:
        time.sleep(0.05)
        windows = [w for w in query("windows") if w["id"] not in old_ids]
        for name, olds in list(pending.items()):
            new = [w for w in windows if app_of(w) == name]
            if not new:
                continue
            first = seen.setdefault(name, time.time())
            # одно окно ставим сразу; если их несколько, даём догрузиться заголовкам
            if len(olds) > 1 and (len(new) < len(olds) or time.time() - first < 1) and time.time() - first < 3:
                continue
            for old in sorted(olds, key=lambda o: not any(w["title"] == o["title"] for w in new)):
                if not new:
                    break
                w = next((w for w in new if w["title"] == old["title"]), new[0])
                new.remove(w)
                place(w["id"], old, remap)
                placed.append((w["id"], old))
            del pending[name]
    if not placed:
        return
    current = next((w["id"] for w in query("windows") if w["is_focused"]), None)
    new_ids = {old["id"]: i for i, old in placed}
    if current is None or current in new_ids.values():
        current = new_ids.get(focused, focused)
    # колонки слева направо; фокус нужен, потому что niri двигает только активную колонку
    tiled = [(i, o) for i, o in placed if o["layout"]["pos_in_scrolling_layout"]]
    for window_id, old in sorted(tiled, key=lambda x: (x[1]["ws"]["idx"], x[1]["layout"]["pos_in_scrolling_layout"])):
        col, row = old["layout"]["pos_in_scrolling_layout"]
        action("focus-window", "--id", window_id)
        if row == 1:
            action("move-column-to-index", col)
        else:
            action("move-column-to-index", col + 1)
            action("consume-or-expel-window-left", "--id", window_id)
            action("set-window-height", "--id", window_id, old["layout"]["window_size"][1])
    if current is not None:
        action("focus-window", "--id", current)

if not dry and not now:
    # при быстром перелистывании обоев работает только последний запуск
    seq_file = cache + "niri-reload.seq"
    seq = str(time.time_ns())
    open(seq_file, "w").write(seq)
    time.sleep(1)
    lock = open(cache + "niri-reload.lock", "w")
    fcntl.flock(lock, fcntl.LOCK_EX)
    if open(seq_file).read() != seq:
        sys.exit()

try:
    state = json.load(open(state_file))
except Exception:
    state = {}
# выключено: только запоминаем текущие цвета, ничего не закрываем
try:
    settings = os.path.join(os.path.dirname(__file__), "..", "settings.json")
    enabled = json.load(open(settings, encoding="utf-8")).get("autoRestartApps", False)
except Exception:
    enabled = False
if enabled and subprocess.run(["niri", "msg", "version"], capture_output=True).returncode != 0:
    enabled = False
todo = []
for name, (restart, files) in APPS.items():
    new = digest(*files)
    changed = name in state and state[name] != new
    changed = changed and enabled
    state[name] = new
    if dry:
        print(name, "changed" if changed else "same")
    elif changed or name == now:
        todo.append(name)

def run(name):
    try:
        APPS[name][0]()
    except Exception as e:
        print(name, e, file=sys.stderr)

if todo:
    try:
        saved, old_ids, focused = snapshot(todo)
    except Exception as e:
        print("snapshot", e, file=sys.stderr)
        saved, old_ids, focused = [], set(), None
    # перезапускаем все разом, окна расставляем по мере появления
    threads = [threading.Thread(target=run, args=(n,)) for n in todo]
    for t in threads:
        t.start()
    try:
        restore(saved, old_ids, focused)
    except Exception as e:
        print("restore", e, file=sys.stderr)
    for t in threads:
        t.join()
if dry:
    for w in snapshot(APPS)[0]:
        print(app_of(w), "стол", w["ws"]["idx"], "колонка", w["layout"]["pos_in_scrolling_layout"], "ширина", w["layout"]["window_size"][0])
json.dump(state, open(state_file, "w"))

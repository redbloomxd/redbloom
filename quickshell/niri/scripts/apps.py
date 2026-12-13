#!/usr/bin/env python3
"""Красит приложения (Ghostty, GTK) в цвета из colors.json. Использование: apps.py <папка шелла>"""
import colorsys, json, os, signal, sys

base = sys.argv[1]
home = os.path.expanduser("~")
c = json.load(open(os.path.join(base, "colors.json")))
try:
    cfg = json.load(open(os.path.join(base, "settings.json")))
except Exception:
    cfg = {}

if cfg.get("uiTheme") == "nothing":
    # в приложениях акцент монохромный: белый на тёмном, чёрный на светлом (красный остаётся только в шелле)
    light_tone = cfg.get("nothingTone") == "white"
    accent = "#111113" if light_tone else "#f2f2f2"
    c.update({"surface": "#000000", "on_surface": "#ffffff", "on_surface_variant": "#b0b0b4",
              "primary": accent, "on_primary": "#ffffff" if light_tone else "#000000", "primary_container": "#2c2c2e",
              "surface_container_low": "#0b0b0c", "surface_container": "#111112",
              "surface_container_high": "#1c1c1e", "surface_container_highest": "#2c2c2e",
              "outline": "#6e6e73", "source": accent})
    ink = "#0a0a0b" if light_tone else "#ffffff"
    soft = "#dcdce1" if light_tone else "#2c2c2e"
    c.update({"on_primary_container": ink, "secondary": "#55555b" if light_tone else "#c7c7cc",
              "secondary_container": soft, "on_secondary_container": ink, "tertiary": accent,
              "tertiary_container": "#55555b" if light_tone else "#d1d1d6",
              "on_tertiary_container": "#ffffff" if light_tone else "#000000", "outline_variant": soft})
    tone_name = cfg.get("nothingTone", "black")
    if tone_name == "graphite":
        c.update({"surface": "#111113", "surface_container_low": "#161618", "surface_container": "#1c1c1f",
                  "surface_container_high": "#2c2c30", "surface_container_highest": "#38383d"})
    elif tone_name == "white":
        c.update({"surface": "#f6f6f8", "on_surface": "#0a0a0b", "on_surface_variant": "#55555b",
                  "primary_container": "#dcdce1", "surface_container_low": "#ffffff", "surface_container": "#ececf0",
                  "surface_container_high": "#ffffff", "surface_container_highest": "#dcdce1", "outline": "#8a8a90"})

def rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))

def tone(hue, light, sat):
    return "#%02x%02x%02x" % tuple(round(v * 255) for v in colorsys.hls_to_rgb(hue % 1, light, sat))

src_h, _, src_s = colorsys.rgb_to_hls(*rgb(c["source"]))

def ansi(deg, light):
    # обычный цвет терминала, чуть подтянутый к цвету обоев, чтобы красный остался красным
    h = deg / 360
    d = ((src_h - h + 0.5) % 1) - 0.5
    if cfg.get("uiTheme") == "nothing" and cfg.get("nothingTone") == "white":
        light -= 0.36  # на светлом фоне цвета терминала темнее
    return tone(h + d * 0.12 * (src_s > 0.1), light, 0.72)

hues = [355, 110, 42, 215, 300, 180]   # red green yellow blue magenta cyan
palette = ([c["surface_container_highest"]] + [ansi(h, 0.72) for h in hues] + [c["on_surface_variant"]] +
           [c["outline"]] + [ansi(h, 0.82) for h in hues] + [c["on_surface"]])

def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        f.write(text)

# ---- Ghostty ----
theme = ["background = " + c["surface"], "foreground = " + c["on_surface"],
         "cursor-color = " + c["primary"], "cursor-text = " + c["on_primary"],
         "selection-background = " + c["primary_container"], "selection-foreground = " + c["on_surface"]]
theme += ["palette = %d=%s" % (i, v) for i, v in enumerate(palette)]
write(home + "/.config/ghostty/themes/material-you", "\n".join(theme) + "\n")

# перечитать настройки в открытых окнах (только если процесс сам ловит этот сигнал)
for pid in filter(str.isdigit, os.listdir("/proc")):
    try:
        if open("/proc/%s/comm" % pid).read().strip() != "ghostty":
            continue
        caught = next(l for l in open("/proc/%s/status" % pid) if l.startswith("SigCgt"))
        if int(caught.split()[1], 16) & (1 << (signal.SIGUSR2 - 1)):
            os.kill(int(pid), signal.SIGUSR2)
    except (OSError, StopIteration):
        pass

# ---- fastfetch: логотип и подписи ----
import re

def tc(h):
    return "38;2;" + ";".join(str(int(h[i:i + 2], 16)) for i in (1, 3, 5))

ff = home + "/.config/fastfetch/"
for name, rules in (
    ("config.jsonc", [(r'("keys"\s*:\s*)"[^"]*"', lambda m: m[1] + '"' + tc(c["primary"]) + '"'),
                      (r'("output"\s*:\s*)"[^"]*"', lambda m: m[1] + '"' + tc(c["on_surface"]) + '"')]),
):
    if os.path.exists(ff + name):
        text = open(ff + name, encoding="utf-8").read()
        for pattern, repl in rules:
            text = re.sub(pattern, repl, text)
        write(ff + name, text)

# настоящий значок Fedora из системы, перекрашенный под тему (Ghostty показывает картинки)
icon = "/usr/share/icons/hicolor/256x256/apps/fedora-logo-icon.png"
if os.path.isdir(ff) and os.path.exists(icon):
    import subprocess
    subprocess.run(["magick", icon, "-trim", "+repage", "-fill", c["primary"], "-colorize", "100", ff + "logo.png"], check=False)

# ---- GTK / libadwaita ----
MARK = "/* material-you: файл перезаписывается шеллом */"
names = {
    "accent_color": "primary", "accent_bg_color": "primary", "accent_fg_color": "on_primary",
    "window_bg_color": "surface", "window_fg_color": "on_surface",
    "view_bg_color": "surface_container_low", "view_fg_color": "on_surface",
    "headerbar_bg_color": "surface_container", "headerbar_fg_color": "on_surface",
    "sidebar_bg_color": "surface_container", "sidebar_fg_color": "on_surface",
    "secondary_sidebar_bg_color": "surface_container_low", "secondary_sidebar_fg_color": "on_surface",
    "card_bg_color": "surface_container_high", "card_fg_color": "on_surface",
    "dialog_bg_color": "surface_container_high", "dialog_fg_color": "on_surface",
    "popover_bg_color": "surface_container_high", "popover_fg_color": "on_surface",
}
css = MARK + "\n" + "".join("@define-color %s %s;\n" % (k, c[v]) for k, v in names.items())
for ver in ("gtk-3.0", "gtk-4.0"):
    p = "%s/.config/%s/gtk.css" % (home, ver)
    # чужой gtk.css не трогаем
    if os.path.exists(p) and not open(p).read().startswith(MARK):
        continue
    write(p, css)

import shutil, subprocess

def solid(h):
    return ";".join(str(int(h[i:i + 2], 16)) for i in (1, 3, 5))

# ---- fish: цвета, ls и промпт с "таблетками" ----
fc = {k: v[1:] for k, v in c.items()}
fish_colors = {
    "normal": fc["on_surface"], "command": fc["primary"] + " --bold", "keyword": fc["tertiary_container"],
    "param": fc["on_surface"], "option": fc["secondary"], "quote": fc["tertiary"], "error": fc["error"] + " --bold",
    "comment": fc["outline"], "operator": fc["tertiary_container"], "end": fc["primary"], "escape": fc["tertiary"],
    "redirection": fc["secondary"], "autosuggestion": fc["outline"], "valid_path": "--underline",
    "selection": "--background=" + fc["primary_container"], "search_match": "--background=" + fc["primary_container"],
}
pager = {"progress": fc["outline"], "prefix": fc["primary"] + " --bold", "completion": fc["on_surface"],
         "description": fc["on_surface_variant"], "selected_background": "--background=" + fc["primary_container"]}
fish = ["# material-you: файл перезаписывается шеллом"]
fish += ["set -g fish_color_%s %s" % kv for kv in fish_colors.items()]
fish += ["set -g fish_pager_color_%s %s" % kv for kv in pager.items()]
ls_parts = {"di": "1;38;2;" + solid(c["primary"]), "ln": "38;2;" + solid(c["tertiary"]),
            "ex": "1;38;2;" + solid(c["tertiary_container"])}
for ext in ("png", "jpg", "jpeg", "webp", "gif", "mp4", "mkv", "mp3", "flac", "blend"):
    ls_parts["*." + ext] = "38;2;" + solid(c["secondary"])
for ext in ("zip", "7z", "tar", "gz", "xz", "rpm"):
    ls_parts["*." + ext] = "38;2;" + solid(c["error"])
fish.append("set -gx LS_COLORS '%s'" % ":".join("%s=%s" % kv for kv in ls_parts.items()))
fish.append('''
function __my_pill --argument-names bg ink text
    set_color $bg; echo -n \\ue0b6
    set_color -b $bg $ink --bold; echo -n $text
    set_color normal; set_color $bg; echo -n \\ue0b4
    set_color normal
end

function fish_prompt
    set -l last $status
    # обои сменились: подхватываем новые цвета без перезапуска
    set -l f ~/.config/fish/material-you.fish
    set -l m (path mtime -- $f)
    if test "$m" != "$__my_mtime"
        set -g __my_mtime $m
        source $f
    end
    echo
    __my_pill %(primary)s %(on_primary)s (prompt_pwd)
    set -l branch (command git branch --show-current 2>/dev/null)
    if test -n "$branch"
        echo -n ' '
        __my_pill %(tertiary_container)s %(on_tertiary_container)s "$branch"
    end
    if test $last -eq 0
        set_color %(primary)s
    else
        set_color %(error)s
    end
    echo -n ' ❯ '
    set_color normal
end

function fish_right_prompt
    if set -q CMD_DURATION; and test $CMD_DURATION -gt 3000
        __my_pill %(secondary_container)s %(on_secondary_container)s (math -s0 $CMD_DURATION / 1000)s
    end
end''' % fc)
write(home + "/.config/fish/material-you.fish", "\n".join(fish) + "\n")

# ---- Firefox ----
CSS_MARK = "/* material-you: файл перезаписывается шеллом */"
chrome = CSS_MARK + """
:root {
  --toolbar-bgcolor: %(surface_container)s !important;
  --toolbar-color: %(on_surface)s !important;
  --lwt-accent-color: %(surface)s !important;
  --lwt-text-color: %(on_surface)s !important;
  --toolbar-field-background-color: %(surface_container_highest)s !important;
  --toolbar-field-color: %(on_surface)s !important;
  --toolbar-field-focus-background-color: %(surface_container_highest)s !important;
  --toolbar-field-focus-color: %(on_surface)s !important;
  --tab-selected-bgcolor: %(primary_container)s !important;
  --tab-selected-textcolor: %(on_primary_container)s !important;
  --arrowpanel-background: %(surface_container_high)s !important;
  --arrowpanel-color: %(on_surface)s !important;
  --arrowpanel-border-color: %(outline_variant)s !important;
  --focus-outline-color: %(primary)s !important;
  --color-accent-primary: %(primary)s !important;
  --tab-border-radius: 18px !important;
  --toolbarbutton-border-radius: 16px !important;
  --arrowpanel-border-radius: 20px !important;
}
#navigator-toolbox, #TabsToolbar, #titlebar { background-color: %(surface)s !important; border: none !important; }
#nav-bar, #PersonalToolbar, #sidebar-main, #sidebar-box { background-color: %(surface_container)s !important; color: %(on_surface)s !important; }
#urlbar-background, .urlbar-background { border-radius: 24px !important; background-color: %(surface_container_highest)s !important; border-color: transparent !important; }
.tab-background[selected], .tab-background[multiselected] { background: %(primary_container)s !important; }
.tabbrowser-tab[selected] .tab-content { color: %(on_primary_container)s !important; }
""" % c
content = CSS_MARK + """
@-moz-document url("about:newtab"), url("about:home"), url("about:blank"), url("about:privatebrowsing") {
  :root, body {
    --newtab-background-color: %(surface)s !important;
    --newtab-background-color-secondary: %(surface_container_high)s !important;
    --newtab-text-primary-color: %(on_surface)s !important;
    --newtab-primary-action-background: %(primary)s !important;
    background-color: %(surface)s !important;
  }
}
""" % c

# Nothing в Firefox: моноширинный шрифт, контрастная активная вкладка, точки на новой вкладке
if cfg.get("uiTheme") == "nothing":
    chrome += """
#navigator-toolbox, #sidebar-main, panel { font-family: "JetBrains Mono", monospace !important; }
.tab-background[selected], .tab-background[multiselected] { background: %(primary)s !important; }
.tabbrowser-tab[selected] .tab-content, .tabbrowser-tab[selected] .tab-close-button { color: %(on_primary)s !important; fill: %(on_primary)s !important; }
#urlbar-background, .urlbar-background { border: 1px solid %(outline)s !important; }
""" % c
    content += """
@-moz-document url("about:newtab"), url("about:home"), url("about:blank"), url("about:privatebrowsing") {
  :root, body {
    --color-accent-primary: %(primary)s !important;
    --color-accent-primary-hover: %(on_surface_variant)s !important;
    --color-accent-primary-active: %(on_surface_variant)s !important;
    --button-background-color-primary: %(primary)s !important;
    --button-background-color-primary-hover: %(on_surface_variant)s !important;
    --button-text-color-primary: %(on_primary)s !important;
    --link-color: %(on_surface)s !important;
    --newtab-primary-element-text-color: %(on_primary)s !important;
    font-family: "JetBrains Mono", monospace !important;
  }
  body { background-image: radial-gradient(%(surface_container_highest)s 1.2px, transparent 1.6px) !important; background-size: 16px 16px !important; }
  img, .icon-wrapper, .logo-and-wordmark .logo { filter: grayscale(1) !important; }
}
""" % c

# Material You в Firefox: чистые тональные слои без грязного смешивания, акцент на вкладке и кнопках
if cfg.get("uiTheme") != "nothing":
    chrome += """
#navigator-toolbox, #TabsToolbar, #titlebar { background-color: %(surface)s !important; }
#nav-bar, #PersonalToolbar, #sidebar-main, #sidebar-box { background-color: %(surface_container)s !important; }
#urlbar-background, .urlbar-background { background-color: %(surface_container_highest)s !important; }
.tab-background[selected], .tab-background[multiselected] { background: %(primary_container)s !important; }
.tabbrowser-tab[selected] .tab-content, .tabbrowser-tab[selected] .tab-close-button { color: %(on_primary_container)s !important; fill: %(on_primary_container)s !important; }
#nav-bar .toolbarbutton-icon { fill: %(primary)s !important; }
""" % c
    content += """
@-moz-document url("about:newtab"), url("about:home"), url("about:blank"), url("about:privatebrowsing") {
  :root, body {
    --color-accent-primary: %(primary)s !important;
    --color-accent-primary-hover: %(primary_container)s !important;
    --button-background-color-primary: %(primary)s !important;
    --button-background-color-primary-hover: %(primary_container)s !important;
    --button-text-color-primary: %(on_primary)s !important;
    --newtab-primary-element-text-color: %(on_primary)s !important;
    --newtab-background-color-secondary: %(surface_container_high)s !important;
    --link-color: %(primary)s !important;
  }
}
""" % c

def ours(path):
    return not os.path.exists(path) or open(path).read().startswith(CSS_MARK)

for root in (home + "/.config/mozilla/firefox", home + "/.mozilla/firefox"):
    if not os.path.isdir(root):
        continue
    for prof in os.listdir(root):
        d = os.path.join(root, prof)
        if not os.path.exists(os.path.join(d, "prefs.js")):
            continue
        for name, text in (("userChrome.css", chrome), ("userContent.css", content)):
            p = os.path.join(d, "chrome", name)
            if ours(p):
                write(p, text)
        userjs = os.path.join(d, "user.js")
        old = open(userjs).read() if os.path.exists(userjs) else ""
        if "legacyUserProfileCustomizations" not in old:
            with open(userjs, "a") as f:
                f.write('user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);\n')

# ---- Spotify (Spicetify) ----
theme_dir = home + "/.config/spicetify/Themes/MaterialYou"
keys = {
    "text": "on_surface", "subtext": "on_surface_variant", "main": "surface", "main-elevated": "surface_container_high",
    "sidebar": "surface_container_low", "player": "surface_container", "card": "surface_container_high",
    "shadow": "surface", "selected-row": "on_surface_variant", "button": "primary", "button-active": "primary",
    "button-disabled": "outline_variant", "tab-active": "primary_container", "notification": "primary_container",
    "notification-error": "error", "misc": "outline", "highlight": "surface_container_highest",
    "highlight-elevated": "surface_container_highest",
}
write(theme_dir + "/color.ini", "[base]\n" + "".join("%s = %s\n" % (k, c[v][1:]) for k, v in keys.items()))
write(theme_dir + "/user.css", """/* material-you */
.Root__nav-bar, .Root__main-view, .Root__right-sidebar { border-radius: 28px !important; overflow: hidden; }
.Root__now-playing-bar { background-color: var(--spice-player); border-radius: 28px; margin: 0 8px 8px; }
.main-card-card { border-radius: 24px !important; }
.main-trackList-trackListRow { border-radius: 18px !important; }
button[data-testid="control-button-playpause"] { background-color: var(--spice-button) !important; color: %(on_primary)s !important; border-radius: 14px !important; transition: border-radius .3s cubic-bezier(.34,1.56,.64,1); }
button[data-testid="control-button-playpause"]:hover { border-radius: 50%% !important; }
.playback-bar, .volume-bar { --progress-bar-height: 8px; --progress-bar-radius: 4px; }
""" % c)

spice = home + "/.spicetify/spicetify"
conf = home + "/.config/spicetify/config-xpui.ini"
if os.path.exists(spice) and os.path.exists(conf) and "= MaterialYou" in open(conf).read():
    subprocess.run([spice, "-q", "-n", "refresh"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=60)

# открытые приложения перезапускаются сами, если их тема изменилась
subprocess.Popen(["python3", os.path.join(base, "scripts", "reload_apps.py")], start_new_session=True,
                 stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

#!/bin/sh
# redbloom: ./setup.sh [путь/к/обоям.png]  (без аргумента ставятся обои из wallpapers/)
# Не тестировался. Для Fedora. Старые конфиги сохраняются в ~/.config-backup-redbloom-*
set -eu
dir="$(cd "$(dirname "$0")" && pwd)"
wall="${1:-}"
[ -z "$wall" ] || wall="$(realpath -e "$wall")"
default_wall="$dir/wallpapers/1788720422-990300-golden-trust.png"
backup="$HOME/.config-backup-redbloom-$(date +%Y%m%d-%H%M%S)"

echo ":: пакеты"
mkdir -p "$HOME/.cache"
sudo dnf install -y --skip-unavailable niri swaybg fish fastfetch grim wl-clipboard libnotify \
    ImageMagick brightnessctl wf-recorder NetworkManager curl pipewire-utils pulseaudio-utils wireplumber \
    python3-pip python3-pillow python3-gobject gstreamer1-plugins-good pipewire-gstreamer \
    firefox nautilus jetbrains-mono-fonts rsms-inter-fonts fontawesome-fonts-all
pip install --user materialyoucolor

if ! command -v qs >/dev/null; then
    echo ":: собираю Quickshell из исходников"
    sudo dnf install -y git cmake ninja-build gcc-c++
    sudo dnf builddep -y quickshell
    src="$HOME/src/quickshell"
    [ -d "$src" ] || git clone https://github.com/quickshell-mirror/quickshell.git "$src"
    git -C "$src" checkout -q 9b0f339b19057f4731bf3b48293307d7ef241671
    cmake -S "$src" -B "$src/build" -G Ninja -DCMAKE_BUILD_TYPE=RelWithDebInfo \
        -DCRASH_HANDLER=OFF -DHYPRLAND=OFF -DI3=OFF
    cmake --build "$src/build"
    sudo cmake --install "$src/build"
fi

if ! command -v ghostty >/dev/null; then
    echo ":: собираю Ghostty из исходников"
    sudo dnf install -y gtk4-devel gtk4-layer-shell-devel libadwaita-devel gettext pkgconf ncurses minisign curl
    tmp="$(mktemp -d "$HOME/.cache/redbloom.XXXXXX")"
    zig="zig-$(uname -m)-linux-0.17.0"
    curl -fL "https://ziglang.org/download/0.17.0/$zig.tar.xz" | tar -xJ -C "$tmp"
    url=https://release.files.ghostty.org/1.4.0/ghostty-1.4.0.tar.gz
    curl -fL "$url" -o "$tmp/ghostty.tar.gz"
    curl -fL "$url.minisig" -o "$tmp/ghostty.tar.gz.minisig"
    minisign -Vm "$tmp/ghostty.tar.gz" -P RWQlAjJC23149WL2sEpT/l0QKy7hMIFhYdQOFy0Z7z7PbneUgvlsnYcV
    tar -xzf "$tmp/ghostty.tar.gz" -C "$tmp"
    (cd "$tmp/ghostty-1.4.0" && DESTDIR="$tmp/out" "$tmp/$zig/zig" build -p /usr/local -Doptimize=ReleaseFast)
    sudo cp -a "$tmp/out/usr/local/." /usr/local/
    rm -rf "$tmp"
fi

echo ":: конфиги (бэкап: $backup)"
for name in niri quickshell/niri fastfetch ghostty fish; do
    [ -d "$dir/$name" ] || continue
    dst="$HOME/.config/$name"
    if [ -e "$dst" ]; then
        mkdir -p "$backup/$(dirname "$name")"
        cp -a "$dst" "$backup/$name"
    fi
    mkdir -p "$dst"
    cp -a "$dir/$name/." "$dst/"
    # пути автора -> твои
    find "$dir/$name" -type f ! -name '*.png' | while read -r f; do
        sed -i "s|/home/kotbruh|$HOME|g" "$dst/${f#"$dir/$name/"}"
    done
done
mkdir -p "$HOME/Pictures/Screenshots" "$HOME/Videos/Screencasts"

echo ":: обои и цвета"
# обои по умолчанию кладём в ~/Pictures, оттуда их берёт выбор обоев в настройках
cp -n "$default_wall" "$HOME/Pictures/"
if [ -z "$wall" ]; then
    wall="$HOME/Pictures/$(basename "$default_wall")"
else
    sed -i "s|\"wallpaper\": \".*\"|\"wallpaper\": \"$wall\"|" "$HOME/.config/quickshell/niri/settings.json"
fi
sh "$HOME/.config/quickshell/niri/scripts/apply.sh" "$wall"

for font in "Material Symbols Rounded" "Symbols Nerd Font"; do
    fc-list : family | grep -q "$font" || echo "!! нет шрифта: $font, поставь вручную"
done
echo "Готово. Перезайди и выбери сессию niri."

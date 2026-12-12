#!/bin/sh
# apply.sh <картинка|""> <вариант>: ставит обои и пересчитывает цвета Material You
dir="$(cd "$(dirname "$0")/.." && pwd)"
img="$1"; variant="${2:-tonalspot}"
mode="$3"
# запуски идут по очереди; если пока ждали пришёл новый, этот устарел и выходит
mkdir -p "$HOME/.cache"
seqf="$HOME/.cache/niri-apply.seq"; seq="$(date +%s%N)"
echo "$seq" > "$seqf"
exec 9>"$HOME/.cache/niri-apply.lock"
flock 9
[ "$(cat "$seqf" 2>/dev/null)" = "$seq" ] || exit 0
if [ -z "$mode" ]; then
  if grep -q '"uiTheme": *"nothing"' "$dir/settings.json"; then mode=nothing; else mode=material; fi
fi
if [ -n "$img" ]; then ln -sf "$img" "$dir/wallpaper-current"; fi
if [ -n "$img" ] || [ -n "$3" ]; then
  wall="$dir/wallpaper-current"
  if [ "$mode" = nothing ]; then
    bw="$HOME/.cache/niri-nothing-wall.png"
    magick "$(readlink -f "$wall")" -colorspace Gray -level 5%,120% "$bw" && wall="$bw"
  fi
  pkill -x swaybg
  nohup setsid swaybg -i "$wall" -m fill >/dev/null 2>&1 9>&- < /dev/null &
fi
python3 "$dir/scripts/colors.py" "$dir/wallpaper-current" "$dir/colors.json" "$variant" "$HOME/.config/niri/matugen.kdl" >/dev/null 2>&1
python3 "$dir/scripts/apps.py" "$dir" >/dev/null 2>&1
if [ "$mode" = nothing ]; then
  sed -i -E 's/(^|[[:space:]])active-color "#[0-9a-fA-F]+"/\1active-color "#ffffff"/; s/inactive-color "#[0-9a-fA-F]+"/inactive-color "#2c2c2e"/; s/backdrop-color "#[0-9a-fA-F]+"/backdrop-color "#000000"/' "$HOME/.config/niri/matugen.kdl"
fi

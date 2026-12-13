# redbloom

**English** | [Русский](#русский)

niri + Quickshell, Material You colors generated from your wallpaper.

<img src="screenshots/01-desktop.png" width="49%"> <img src="screenshots/02-launcher.png" width="49%">
<img src="screenshots/04-notification.png" width="49%"> <img src="screenshots/05-terminal.png" width="49%">

```
./setup.sh [path/to/wallpaper.png]
```

Without an argument the bundled wallpaper from `wallpapers/` is used.

Fedora, untested. `/home/kotbruh` paths in the configs are replaced with yours.
Screen recording currently requires an NVIDIA GPU (`h264_nvenc`).

On-screen keyboard (`Mod+Z`) and the hold-Alt+Shift layout picker need access to input devices (then reboot). Note: the `input` group lets any of your programs read the keyboard. The keyboard's translator sends the typed text to Google.

```
sudo usermod -aG input $USER
echo 'KERNEL=="uinput", GROUP="input", MODE="0660", OPTIONS+="static_node=uinput"' | sudo tee /etc/udev/rules.d/99-uinput.rules
```

## Русский

niri + Quickshell, цвета Material You из обоев.

```
./setup.sh [путь/к/обоям.png]
```

Без аргумента ставятся обои из `wallpapers/`.

Fedora, не тестировался. Пути `/home/kotbruh` в конфигах заменяются на твои.
Запись экрана пока работает только на NVIDIA (`h264_nvenc`).

Экранной клавиатуре (`Mod+Z`) и выбору раскладки по удержанию Alt+Shift нужен доступ к устройствам ввода (потом перезагрузка). Учти: группа `input` позволяет любой твоей программе читать клавиатуру. Переводчик в клавиатуре отправляет набранное в Google.

```
sudo usermod -aG input $USER
echo 'KERNEL=="uinput", GROUP="input", MODE="0660", OPTIONS+="static_node=uinput"' | sudo tee /etc/udev/rules.d/99-uinput.rules
```

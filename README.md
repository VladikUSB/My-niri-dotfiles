# niri dotfiles

Скопированные файлы моей настройки niri. Оригиналы остались на своих местах в `~/.config` и `~/.local/bin`.

## Что входит

| Файл | Назначение |
| --- | --- |
| `.config/niri/config.kdl` | Конфиг niri: бинды, гапсы, скругления, рамки, правила окон, скриншоты |
| `.config/waybar/config.jsonc` | Модули Waybar, включая кнопку питания |
| `.config/waybar/style.css` | Тема Waybar под палитру обоев |
| `.config/mako/config` | Уведомления mako в стиле niri |
| `.config/fuzzel/fuzzel.ini` | Тема fuzzel для меню питания и скриншотов |
| `.config/kdeglobals` | Цвета, шрифты и параметры KDE/Qt (тёмная палитра, GoMono Nerd Font) |
| `.config/dolphinrc` | Настройки Dolphin (скрытое меню, размер иконок) |
| `.config/breezerc` | Прозрачность меню Breeze |
| `.config/qt6ct/qt6ct.conf` | Qt6: Fusion, шрифты, диалоги KDE |
| `.config/environment.d/99-kde-theme.conf` | `QT_QPA_PLATFORMTHEME=kde` для Qt-приложений |
| `.local/bin/clipboard-picker` | GTK3-пикер буфера обмена с миниатюрами (cliphist) |
| `.local/bin/screenshot-menu` | Обёртка над встроенным скриншотом niri с меню «копировать / сохранить» |
| `.local/bin/power-menu` | Меню питания для Waybar (fuzzel) |
| `install.sh` | Установка пакетов, копирование конфигов и перезагрузка сессии |

## Что настроено

- `Mod+V` — буфер обмена с миниатюрами скриншотов, поиском, прокруткой и закрытием при потере фокуса.
- `Win+Shift+S` — встроенный скриншот niri. После выделения появляется меню по центру:
  - скопировать в буфер обмена;
  - сохранить в `~/Pictures/Screenshots`;
  - отмена (ничего не сохраняется).
- `Mod+E` — запуск Dolphin.
- Waybar: кнопка `⏻` с меню «Выключить / Перезагрузить / Спящий режим / Выйти из сеанса».
- Уменьшенные гапсы (`6`), скругления окон `10px`, рамки в цветах обоев.
- Mako: тёмные уведомления, скругления, акценты из палитры обоев.

## Qt/KDE

Файлы `kdeglobals`, `dolphinrc`, `breezerc` и `qt6ct/qt6ct.conf` скопированы из рабочей системы без изменений, поэтому Dolphin и другие Qt-приложения выглядят так же, как в оригинале. Палитра задана прямо в `kdeglobals`, отдельный файл цветовой схемы не нужен.

`~/.config/environment.d/99-kde-theme.conf` выставляет `QT_QPA_PLATFORMTHEME=kde`, чтобы Qt использовал `plasma-integration` и настройки KDE. Переменная подхватывается при следующем входе; для текущей сессии можно выполнить:

```sh
export QT_QPA_PLATFORMTHEME=kde
```

Для корректных иконок и диалогов Dolphin нужны `plasma-integration` и `breeze-icons`, а стиль Breeze даёт пакет `breeze` (Debian — `breeze`, Fedora — `kde-style-breeze`, openSUSE — `breeze6`). Запускать сеанс Plasma при этом не нужно. Но на Arch `plasma-integration` по зависимостям тянет `xdg-desktop-portal-kde` → `plasma-workspace` → `kwin`, то есть установится большая часть Plasma, хотя оболочка не запускается. Если нужен минимальный набор без Plasma-пакетов, остаётся `qt6ct` + `breeze`, но палитра будет из `darker.conf`, а не из `kdeglobals`. `qt6ct` оставлен как запасной вариант оформления Qt6. Шрифт `GoMono Nerd Font` должен быть установлен, иначе KDE/Qt подставит другой моноширинный шрифт.

## Зависимости

- `niri`, `waybar`, `mako`
- `cliphist`, `wl-clipboard` (`wl-copy`, `wl-paste`; в историю пишется только обычный буфер, выделение текста primary туда не попадает)
- `fuzzel`
- `python`, `python-gobject`, GTK3, `gdk-pixbuf2` — для пикера буфера обмена
- `alacritty`, `swaybg`, `swaylock`, `brightnessctl`, `playerctl`, `pavucontrol` — команды из биндов и Waybar
- `networkmanager` — модуль сети в Waybar
- `pipewire`, `wireplumber` (и `pipewire-pulse` для PulseAudio-приложений) — `wpctl` и звук; вместо них можно оставить PulseAudio
- `qt6ct`, `plasma-integration`, `breeze`/`breeze-icons` — Qt/KDE-оформление Dolphin
- шрифт `GoMono Nerd Font` (в Arch: `ttf-go-nerd`)
- опционально `dolphin` для файлового менеджера

## Установка

Сначала лучше сделать резервную копию текущих конфигов, затем:

```sh
./install.sh
```

Скрипт сам определит пакетный менеджер (Arch/CachyOS, Debian/Ubuntu, Fedora, openSUSE), установит зависимости, скопирует конфиги, сделает резервную копию старых файлов и перезагрузит niri/waybar/mako.

На Arch и Arch-based дистрибутивах (`CachyOS`, `Manjaro`, `EndeavourOS` и т. п.) дополнительно ставятся `python`, `alacritty`, `swaybg`, `swaylock`, `brightnessctl`, `playerctl`, `pavucontrol`, `networkmanager` и, если нет `wpctl`, пакеты PipeWire. Сами сервисы скрипт не включает:

```sh
sudo systemctl enable --now NetworkManager
systemctl --user enable --now pipewire pipewire-pulse wireplumber
```

Если в системе уже есть PulseAudio, установщик не трогает звуковые пакеты.

Полезные варианты:

```sh
./install.sh --no-packages   # только конфиги, без установки пакетов
./install.sh --no-reload     # без перезагрузки niri/waybar/mako
./install.sh --dry-run       # показать, что будет сделано
```

Либо вручную:

```sh
cp -r .config/* ~/.config/
cp .local/bin/* ~/.local/bin/
chmod +x ~/.local/bin/clipboard-picker ~/.local/bin/screenshot-menu ~/.local/bin/power-menu
```

Перезагрузить niri и Waybar:

```sh
niri msg action load-config-file
pkill -SIGUSR2 waybar
systemctl --user restart mako
```

В `config.kdl` бинды используют абсолютные пути вида `/home/vladikusb/.local/bin/...` — при другом имени пользователя их нужно поправить.

## Примечание про скриншоты

Встроенная скриншотилка niri при подтверждении всегда кладёт снимок в буфер обмена. Обёртка `screenshot-menu` временно останавливает watcher'ы `cliphist`, сразу возвращает прежний буфер и показывает меню. Поэтому без явного выбора «Скопировать» снимок не остаётся ни в буфере, ни в истории, а временный файл удаляется.

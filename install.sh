#!/usr/bin/env bash
# Установка niri-dotfiles: пакеты, конфиги и перезагрузка текущей сессии.
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.config/niri-dotfiles-backup-$(date +%Y%m%d-%H%M%S)"

INSTALL_PACKAGES=1
DO_RELOAD=1
DRY_RUN=0

usage() {
    cat <<'EOF'
Usage: ./install.sh [options]

Options:
  --no-packages   не устанавливать пакеты
  --no-reload     не перезагружать niri/waybar/mako
  --dry-run       показать действия без изменений
  -h, --help      показать эту справку

По умолчанию скрипт устанавливает нужные пакеты через пакетный менеджер
системы, копирует конфиги в ~/.config и ~/.local/bin, делает резервную копию
существующих файлов и перезагружает niri, waybar и mako.
EOF
}

for arg in "$@"; do
    case "$arg" in
        --no-packages) INSTALL_PACKAGES=0 ;;
        --no-reload) DO_RELOAD=0 ;;
        --dry-run) DRY_RUN=1 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Неизвестный аргумент: $arg" >&2; usage; exit 1 ;;
    esac
done

run() {
    printf '+'
    printf ' %q' "$@"
    printf '\n'
    if [ "$DRY_RUN" -eq 1 ]; then
        return 0
    fi
    "$@"
}

as_root() {
    if [ "$(id -u)" -eq 0 ]; then
        run "$@"
    elif command -v sudo >/dev/null 2>&1; then
        run sudo "$@"
    else
        echo "Нужны права root, но sudo не найден." >&2
        exit 1
    fi
}

install_arch() {
    local packages=(
        niri waybar mako cliphist wl-clipboard fuzzel
        python python-gobject gtk3 gdk-pixbuf2
        ttf-jetbrains-mono dolphin
        qt6ct breeze breeze-icons ttf-go-nerd xdg-desktop-portal-gtk
        alacritty swaybg swaylock brightnessctl playerctl pavucontrol
        networkmanager
    )

    # wpctl из WirePlumber нужен для клавиш громкости.
    # Не трогаем звук, если в системе уже есть PulseAudio.
    if ! command -v wpctl >/dev/null 2>&1; then
        if pacman -Qq pulseaudio >/dev/null 2>&1; then
            echo "Обнаружен PulseAudio: пакеты PipeWire не добавляю." >&2
        else
            packages+=(pipewire pipewire-pulse wireplumber)
        fi
    fi

    as_root pacman -S --needed --noconfirm "${packages[@]}"
}

install_debian() {
    local packages=(
        niri waybar mako-notifier cliphist wl-clipboard fuzzel
        python3-gi gir1.2-gtk-3.0 gir1.2-gdkpixbuf-2.0
        fonts-jetbrains-mono dolphin
        qt6ct breeze-icon-theme breeze xdg-desktop-portal-gtk
    )
    as_root apt-get update
    as_root apt-get install -y "${packages[@]}"
}

install_fedora() {
    local packages=(
        niri waybar mako cliphist wl-clipboard fuzzel
        python3-gobject gtk3 gdk-pixbuf2
        jetbrains-mono-fonts dolphin
        qt6ct kf6-breeze-icons kde-style-breeze xdg-desktop-portal-gtk
    )
    as_root dnf install -y "${packages[@]}"
}

install_suse() {
    local packages=(
        niri waybar mako cliphist wl-clipboard fuzzel
        python3-gobject gtk3 gdk-pixbuf
        typelib-1_0-Gtk-3_0 typelib-1_0-GdkPixbuf-2_0
        jetbrains-mono-fonts dolphin
        qt6ct kf6-breeze-icons breeze6 xdg-desktop-portal-gtk
    )
    as_root zypper --non-interactive install "${packages[@]}"
}

install_packages() {
    local ids
    ids="$(. /etc/os-release 2>/dev/null; printf '%s %s' "${ID:-}" "${ID_LIKE:-}")"
    case "$ids" in
        *arch*|*cachyos*|*manjaro*) install_arch ;;
        *debian*|*ubuntu*|*mint*) install_debian ;;
        *fedora*) install_fedora ;;
        *suse*) install_suse ;;
        *)
            echo "Не удалось определить пакетный менеджер (ID: $ids)." >&2
            echo "Установите зависимости вручную или запустите с --no-packages." >&2
            exit 1
            ;;
    esac
}

backup_file() {
    local dest="$1"
    [ -e "$dest" ] || [ -L "$dest" ] || return 0
    local rel="${dest#"$HOME"/}"
    mkdir -p "$BACKUP_DIR/$(dirname -- "$rel")"
    cp -a -- "$dest" "$BACKUP_DIR/$rel"
    echo "Резервная копия: $dest -> $BACKUP_DIR/$rel"
}

install_file() {
    local rel="$1" mode="$2"
    local src="$REPO_DIR/$rel"
    local dest="$HOME/$rel"

    if [ ! -f "$src" ]; then
        echo "Не найден файл: $src" >&2
        exit 1
    fi

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Будет установлен: $rel"
        return 0
    fi

    backup_file "$dest"
    mkdir -p "$(dirname -- "$dest")"

    if [ "$rel" = ".config/niri/config.kdl" ]; then
        # Бинды в конфиге используют абсолютный путь /home/vladikusb.
        local tmp_dest="${dest}.tmp.$$"
        sed "s|/home/vladikusb|$HOME|g" "$src" >"$tmp_dest"
        chmod "$mode" "$tmp_dest"
        mv -f -- "$tmp_dest" "$dest"
    else
        install -m "$mode" "$src" "$dest"
    fi
    echo "Установлен: $dest"
}

reload_session() {
    [ "$DRY_RUN" -eq 0 ] || return 0

    local niri_bin=""
    if [ -x /usr/bin/niri ]; then
        niri_bin=/usr/bin/niri
    elif [ -x "$HOME/.local/bin/niri" ]; then
        niri_bin="$HOME/.local/bin/niri"
    elif command -v niri >/dev/null 2>&1; then
        niri_bin="$(command -v niri)"
    fi

    if [ -n "$niri_bin" ] && [ -n "${NIRI_SOCKET:-}" ]; then
        "$niri_bin" msg action load-config-file >/dev/null 2>&1 || true
        echo "niri: конфиг перезагружен."
    fi

    if command -v pkill >/dev/null 2>&1 && pgrep -x waybar >/dev/null 2>&1; then
        pkill -SIGUSR2 waybar 2>/dev/null || true
        echo "waybar: конфиг перезагружен."
    fi

    if command -v makoctl >/dev/null 2>&1 && pgrep -x mako >/dev/null 2>&1; then
        makoctl reload >/dev/null 2>&1 || true
        echo "mako: конфиг перезагружен."
    fi

    # В текущей сессии spawn-at-startup не выполняется — запускаем watcher вручную.
    # Следим только за обычным буфером обмена, не за primary (выделением текста).
    if command -v wl-paste >/dev/null 2>&1 && [ -n "${WAYLAND_DISPLAY:-}" ]; then
        if ! pgrep -f '^wl-paste --watch cliphist store$' >/dev/null 2>&1; then
            setsid -f wl-paste --watch cliphist store >/dev/null 2>&1 || true
        fi
        echo "cliphist: watcher запущен."
    fi
}

if [ "$INSTALL_PACKAGES" -eq 1 ]; then
    echo "Установка пакетов…"
    install_packages
else
    echo "Установка пакетов пропущена (--no-packages)."
fi

echo "Установка конфигов…"
install_file ".config/niri/config.kdl" 644
install_file ".config/waybar/config.jsonc" 644
install_file ".config/waybar/style.css" 644
install_file ".config/mako/config" 644
install_file ".config/fuzzel/fuzzel.ini" 644
install_file ".config/kdeglobals" 644
install_file ".config/dolphinrc" 644
install_file ".config/breezerc" 644
install_file ".config/qt6ct/qt6ct.conf" 644
install_file ".config/qt6ct/colors/kde.conf" 644
install_file ".config/environment.d/99-kde-theme.conf" 644
install_file ".local/bin/clipboard-picker" 755
install_file ".local/bin/screenshot-menu" 755
install_file ".local/bin/power-menu" 755

if [ "$DO_RELOAD" -eq 1 ]; then
    reload_session
else
    echo "Перезагрузка сессии пропущена (--no-reload)."
fi

echo
echo "Готово."
if [ -d "$BACKUP_DIR" ]; then
    echo "Резервные копии: $BACKUP_DIR"
fi
echo "Если niri/waybar не были запущены, изменения применятся после следующего входа."

#!/usr/bin/env bash
# Встановлення NyxilumLang (nx + Nx IDE) однією командою - Linux і macOS:
#
#   curl -fsSL https://raw.githubusercontent.com/Faneraiy14/NyxilumNode/main/install.sh | bash
#
# Без sudo: усе в ~/.nyx, команда nx - у ~/.local/bin, на Linux - ярлик
# «Nx IDE» у меню й на робочому столі. Повторний запуск = оновлення
# (або nx update-self). Старий nx 1.x (на C#), що стояв у ~/.nyx, замінюється.
#
# З прапорцем (… | bash -s -- --beta):
#   --beta  найновіший випуск разом із бетами - окремо, у ~/.nyx2, команда nx2
#   --v1    останній nx на C# (1.10.5: віджети gui* і createCanvas) - окремо, у ~/.nyx1, команда nx1
#
# Усе - у main, виклик - останнім рядком: якщо завантаження самого скрипта обірветься, не виконається нічого.
set -euo pipefail

main() {
repo="Faneraiy14/NyxilumNode"
v1_tag="v1.10.5"
bin="$HOME/.local/bin"
mode="${1:-}"
case "$mode" in
    ''|--beta|--v1) ;;
    *) echo "Невідомий прапорець: $mode (є: --beta, --v1)" >&2; exit 1 ;;
esac

case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) rid="linux-x64" ;;
    Linux-aarch64|Linux-arm64) rid="linux-arm64" ;;
    Darwin-x86_64) rid="osx-x64" ;;
    Darwin-arm64) rid="osx-arm64" ;;
    *) echo "Для $(uname -s) $(uname -m) готової збірки нема (є Linux x64/arm64, macOS x64/arm64)." >&2; exit 1 ;;
esac

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# чи є файл за адресою: GET одного байта, а не HEAD - підписані адреси сховища GitHub можуть не відповідати на HEAD
have() { curl -fsL -r 0-0 -o /dev/null "$1" 2>/dev/null; }

path_hint() {
    case ":$PATH:" in
        *":$bin:"*) echo "$1" ;;
        *)
            local rc="$HOME/.bashrc"
            [ "${SHELL##*/}" = "zsh" ] && rc="$HOME/.zshrc"
            if ! grep -q '.local/bin' "$rc" 2>/dev/null; then
                echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$rc"
            fi
            echo "Відкрий новий термінал (або source $rc) - і буде команда $2."
            ;;
    esac
}

if [ "$mode" = "--v1" ]; then
    if [ "$rid" = linux-arm64 ]; then echo "nx 1.x для Linux ARM64 не випускали." >&2; exit 1; fi
    dest="$HOME/.nyx1"
    url="https://github.com/$repo/releases/download/$v1_tag/Nx-$rid.tar.gz"
    echo "Завантажую $url ..."
    curl -fL --progress-bar "$url" -o "$tmp/nx.tar.gz"
    mkdir -p "$tmp/new"
    tar -xzf "$tmp/nx.tar.gz" -C "$tmp/new"
    rm -rf "$dest/ide" "$dest/lib" "$dest/Nx"
    mkdir -p "$dest" "$bin"
    cp -R "$tmp/new"/. "$dest/"
    chmod +x "$dest/Nx"
    ln -sf "$dest/Nx" "$bin/nx1"
    echo
    echo "Готово: $("$dest/Nx" --version) у $dest. Звичайна команда nx не змінилась."
    path_hint "Запуск: nx1 файл.nx" nx1
    exit 0
fi

# адреса архіву: спершу - останній випуск (без API, тож без його ліміту запитів); якщо там архіву для цієї платформи
# ще нема (або просили --beta) - найновіший, де він є (API віддає від нових до старих)
url=""
if [ -z "$mode" ]; then
    u="https://github.com/$repo/releases/latest/download/nx-$rid.tar.gz"
    # .sha256 є лише в нового nx: назви файлів GitHub порівнює без регістру, тож nx-… знайшов би й Nx-… від 1.x
    if have "$u.sha256"; then url="$u"; fi
fi
if [ -z "$url" ]; then
    want='v2\.[0-9]*\.[0-9]*'
    [ "$mode" = "--beta" ] && want='v2\.[^"]*'
    tags=$(curl -fsSL "https://api.github.com/repos/$repo/releases?per_page=50" \
        | sed -n 's/.*"tag_name": *"\('"$want"'\)".*/\1/p') || tags=""
    for t in $tags; do
        u="https://github.com/$repo/releases/download/$t/nx-$rid.tar.gz"
        if have "$u.sha256"; then url="$u"; break; fi
    done
fi
[ -n "$url" ] || { echo "Не знайдено випуску nx з архівом для $rid (або GitHub зараз не відповідає)." >&2; exit 1; }

dest="$HOME/.nyx"; cmd=nx
if [ "$mode" = "--beta" ]; then dest="$HOME/.nyx2"; cmd=nx2; fi
echo "Завантажую $url ..."
curl -fL --progress-bar "$url" -o "$tmp/nx.tar.gz"
curl -fsSL "$url.sha256" -o "$tmp/nx.sha256"
want=$(cut -d' ' -f1 < "$tmp/nx.sha256")
if command -v sha256sum >/dev/null 2>&1; then got=$(sha256sum "$tmp/nx.tar.gz" | cut -d' ' -f1)
else got=$(shasum -a 256 "$tmp/nx.tar.gz" | cut -d' ' -f1); fi
[ -n "$want" ] && [ "$got" = "$want" ] || { echo "Контрольна сума архіву не збігається - нічого не встановлено." >&2; exit 1; }
mkdir -p "$tmp/new"
tar -xzf "$tmp/nx.tar.gz" -C "$tmp/new"
# перевірити ДО заміни: якщо новий nx тут не запускається, старий має лишитись
chmod +x "$tmp/new/nx"
ver=$("$tmp/new/nx" --version) || { echo "Новий nx на цьому комп'ютері не запускається - нічого не змінено." >&2; exit 1; }

# Усе своє - цілком нове (даних користувача тут нема: вони в ~/.nyx-ide і в теках з програмами). nx спершу видалити:
# macOS кешує підпис коду за файлом, і перезапис підписаного Mach-O на місці дає «Killed: 9»; Nx - від 1.x
# (на macOS це той самий файл, що й nx)
mkdir -p "$dest"
rm -rf "$dest/lib" "$dest/tools" "$dest/ide" "$dest/Nx" "$dest/nx"
cp -R "$tmp/new"/. "$dest/"
mkdir -p "$bin"
ln -sf "$dest/nx" "$bin/$cmd"
if [ "$cmd" = nx2 ]; then
    echo
    echo "Готово: $ver у $dest. Звичайна команда nx і ярлик не змінились."
    path_hint "Команда nx2 уже доступна. Nx IDE: nx2 ide. Оновлення: nx2 update-self." nx2
    exit 0
fi

if [ "$(uname -s)" = "Linux" ] && [ -f "$dest/ide/src/ide.nx" ]; then
    apps="$HOME/.local/share/applications"
    mkdir -p "$apps"
    cat > "$apps/nx-ide.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Nx IDE
Comment=Середовище NyxilumLang: блоки (як Scratch) і код
Exec="$dest/nx" ide
Icon=$dest/ide/assets/icon.png
Terminal=false
Categories=Development;
DESKTOP
    desk="$(xdg-user-dir DESKTOP 2>/dev/null || echo "$HOME/Desktop")"
    if [ -d "$desk" ]; then
        cp "$apps/nx-ide.desktop" "$desk/Nx IDE.desktop"
        chmod +x "$desk/Nx IDE.desktop"
        gio set "$desk/Nx IDE.desktop" metadata::trusted true 2>/dev/null || true
    fi
fi

echo
echo "Готово: $ver у $dest"
path_hint "Команда nx уже доступна. Nx IDE: nx ide. Оновлення: nx update-self." nx
}

main "$@"

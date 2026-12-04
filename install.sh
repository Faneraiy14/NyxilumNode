#!/usr/bin/env bash
# Встановлення NyxilumLang (nx + Nx IDE) однією командою - Linux і macOS:
#
#   curl -fsSL https://raw.githubusercontent.com/Faneraiy14/NyxilumNode/main/install.sh | bash
#
# Без sudo: усе в ~/.nyx, команда nx - у ~/.local/bin, на Linux - ярлик
# «Nx IDE» у меню й на робочому столі. Повторний запуск = оновлення
# (або nx update-self).
#
# Новий nx (v2, без .NET, бета) - з прапорцем --beta:
#   curl -fsSL https://raw.githubusercontent.com/Faneraiy14/NyxilumNode/main/install.sh | bash -s -- --beta
# Ставиться окремо в ~/.nyx2 (старий nx на C# у ~/.nyx не чіпається), команда nx
# дивиться на новий; назад - цей самий скрипт без --beta. Nx IDE є лише в старому nx.
set -euo pipefail

repo="Faneraiy14/NyxilumNode"
dest="$HOME/.nyx"
bin="$HOME/.local/bin"

case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) rid="linux-x64" ;;
    Linux-aarch64|Linux-arm64) rid="linux-arm64" ;;
    Darwin-x86_64) rid="osx-x64" ;;
    Darwin-arm64) rid="osx-arm64" ;;
    *) echo "Для $(uname -s) $(uname -m) готової збірки нема (є Linux x64/arm64, macOS x64/arm64)." >&2; exit 1 ;;
esac
# Linux ARM64 - лише новий nx (v2, без .NET): старого nx на C# для нього не випускали
if [ "$rid" = linux-arm64 ] && [ "${1:-}" != "--beta" ]; then
    echo "Для Linux ARM64 є лише новий nx: bash install.sh --beta" >&2; exit 1
fi

if [ "${1:-}" = "--beta" ]; then
    # найновіший реліз гілки 2.x, у якому Є архів для цієї платформи (API - від нових до старих)
    tags=$(curl -fsSL "https://api.github.com/repos/$repo/releases?per_page=50" \
        | sed -n 's/.*"tag_name": *"\(v2\.[^"]*\)".*/\1/p')
    [ -n "$tags" ] || { echo "Релізів нового nx (v2) ще нема." >&2; exit 1; }
    tag=""
    for t in $tags; do
        # GET одного байта, а не HEAD: підписані адреси сховища GitHub можуть не відповідати на HEAD
        if curl -fsL -r 0-0 -o /dev/null "https://github.com/$repo/releases/download/$t/nx-$rid.tar.gz"; then tag="$t"; break; fi
    done
    [ -n "$tag" ] || { echo "У релізах нового nx (v2) нема архіву для $rid." >&2; exit 1; }
    dest="$HOME/.nyx2"
    url="https://github.com/$repo/releases/download/$tag/nx-$rid.tar.gz"
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT
    echo "Завантажую $url ..."
    curl -fL --progress-bar "$url" -o "$tmp/nx.tar.gz"
    curl -fsSL "$url.sha256" -o "$tmp/nx.sha256"
    want=$(cut -d' ' -f1 < "$tmp/nx.sha256")
    if command -v sha256sum >/dev/null 2>&1; then got=$(sha256sum "$tmp/nx.tar.gz" | cut -d' ' -f1)
    else got=$(shasum -a 256 "$tmp/nx.tar.gz" | cut -d' ' -f1); fi
    [ -n "$want" ] && [ "$got" = "$want" ] || { echo "Контрольна сума архіву не збігається - нічого не встановлено." >&2; exit 1; }
    mkdir -p "$tmp/new"
    tar -xzf "$tmp/nx.tar.gz" -C "$tmp/new"
    mkdir -p "$dest"
    # nx - спершу видалити: macOS кешує підпис коду за файлом, і перезапис підписаного Mach-O на місці
    # (cp) дає «Killed: 9» при наступному запуску; новий файл - новий inode
    rm -rf "$dest/lib" "$dest/tools" "$dest/nx"
    cp -R "$tmp/new"/. "$dest/"
    chmod +x "$dest/nx"
    mkdir -p "$bin"
    ln -sf "$dest/nx" "$bin/nx"
    echo
    echo "Готово: $("$dest/nx" --version) у $dest"
    echo "Оновлення: nx update-self. Повернутись до старого nx (з Nx IDE): цей скрипт без --beta."
    case ":$PATH:" in
        *":$bin:"*) ;;
        *) echo "Додай $bin у PATH (або відкрий новий термінал)." ;;
    esac
    exit 0
fi

url="https://github.com/$repo/releases/latest/download/Nx-$rid.tar.gz"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
echo "Завантажую $url ..."
curl -fL --progress-bar "$url" -o "$tmp/nx.tar.gz"
mkdir -p "$tmp/new"
tar -xzf "$tmp/nx.tar.gz" -C "$tmp/new"

# ide/src, lib - замінюються цілком (даних користувача там нема:
# вони в ~/.nyx-ide і в теках з програмами)
mkdir -p "$dest"
rm -rf "$dest/ide/src" "$dest/ide/examples" "$dest/ide/extensions" "$dest/lib"
cp -R "$tmp/new"/. "$dest/"
chmod +x "$dest/Nx"

mkdir -p "$bin"
ln -sf "$dest/Nx" "$bin/nx"

if [ "$(uname -s)" = "Linux" ]; then
    apps="$HOME/.local/share/applications"
    mkdir -p "$apps"
    cat > "$apps/nx-ide.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Nx IDE
Comment=Середовище NyxilumLang: блоки (як Scratch) і код
Exec="$dest/Nx" ide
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
echo "Готово: $("$dest/Nx" --version)"
case ":$PATH:" in
    *":$bin:"*) echo "Команда nx уже доступна. Nx IDE: nx ide (або ярлик «Nx IDE»)." ;;
    *)
        rc="$HOME/.bashrc"
        [ "${SHELL##*/}" = "zsh" ] && rc="$HOME/.zshrc"
        if ! grep -q '.local/bin' "$rc" 2>/dev/null; then
            echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$rc"
        fi
        echo "Відкрий новий термінал (або source $rc) - і буде команда nx."
        ;;
esac

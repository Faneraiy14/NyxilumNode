#!/usr/bin/env bash
# Інсталятор на справжній системі (раннер GitHub): поверх 1.10.5 - як у того, хто оновлюється, - потім видалення.
#   bash installer/check-installer.sh RID ВЕРСІЯ <файл .exe|.deb|.pkg>
# Ставить у систему й потребує прав: НЕ запускати на своєму комп'ютері (тому лише з CI=true).
set -euo pipefail
[ "${CI:-}" = true ] || { echo "лише в CI: скрипт ставить і видаляє пакет у системі" >&2; exit 1; }
rid="$1"; ver="$2"; f="$3"
old="https://github.com/Faneraiy14/NyxilumNode/releases/download/v1.10.5"
w="$(mktemp -d)"
printf 'import "strings"\nprint(capitalize("nx"))\n' > "$w/h.nx"
say() { echo "== $*"; }
# $1 - встановлений nx, $2 - його тека
check() {
    [ "$("$1" --version | tr -d '\r')" = "Nx v$ver (nyxvm)" ] || { echo "не та версія: $("$1" --version)"; exit 1; }
    [ "$("$1" "$w/h.nx" | tr -d '\r')" = Nx ] || { echo "нема стандартної бібліотеки"; exit 1; }
    [ "$("$1" check "$w/h.nx" | tr -d '\r')" = OK ] || { echo "нема інструментів"; exit 1; }
    "$1" ide --help | grep -q 'nx ide' || { echo "нема команди nx ide"; exit 1; }
    [ -f "$2/ide/src/ide.nx" ] || { echo "нема ide/"; exit 1; }
    say "встановлений nx працює: $("$1" --version | tr -d '\r')"
}
case "$rid" in
win-x64)
    app="$(cygpath "$LOCALAPPDATA")/Programs/Nyx"
    w="$(cygpath -m "$w")"
    # MSYS2_ARG_CONV_EXCL: /VERYSILENT - прапорець, а не шлях
    curl -fsSL -o "$w/old.exe" "$old/Nx-win-x64-setup.exe"
    MSYS2_ARG_CONV_EXCL='*' "$w/old.exe" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /CURRENTUSER
    "$app/Nx.exe" --version; touch "$app/lib/zalyshok.nx"
    MSYS2_ARG_CONV_EXCL='*' "$f" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /CURRENTUSER
    check "$app/nx.exe" "$app"
    [ ! -e "$app/lib/zalyshok.nx" ] || { echo "стара lib/ не прибрана"; exit 1; }
    ls "$(cygpath "$APPDATA")/Microsoft/Windows/Start Menu/Programs/Nyx/"
    MSYS2_ARG_CONV_EXCL='*' reg query 'HKCU\Environment' /v Path | grep -qi 'Programs\\Nyx' || { echo "нема в PATH"; exit 1; }
    setup() { MSYS2_ARG_CONV_EXCL='*' "$f" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /CURRENTUSER "$@"; }
    # видалення повертається одразу, а працює ще якусь мить
    remove() {
        MSYS2_ARG_CONV_EXCL='*' "$1/unins000.exe" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART
        for _ in $(seq 60); do [ -e "$1/nx.exe" ] || [ -e "$1/unins000.exe" ] || return 0; sleep 1; done
        echo "не видалилось: $1"; ls "$1"; exit 1
    }
    remove "$app"
    [ ! -e "$app/lib" ] && [ ! -e "$app/tools" ] && [ ! -e "$app/ide" ] || { echo "після видалення щось лишилось"; ls -R "$app" | head; exit 1; }
    if MSYS2_ARG_CONV_EXCL='*' reg query 'HKCU\Environment' /v Path | grep -qi 'Programs\\Nyx'; then echo "після видалення лишилось у PATH"; exit 1; fi
    # тека людини, де вже є свої lib і tools: чуже лишається після встановлення, оновлення й видалення
    for d in dev Nyx; do
        own="C:/nxcheck/$d"; mkdir -p "$own/lib" "$own/tools"; echo моє > "$own/lib/mine.txt"; echo моє > "$own/tools/mine.txt"
        kept() { [ -f "$own/lib/mine.txt" ] && [ -f "$own/tools/mine.txt" ] || { echo "$own: чужі файли стерто ($1)"; exit 1; }; }
        setup "/DIR=C:\\nxcheck\\$d"; check "$own/nx.exe" "$own"; kept встановлення
        setup "/DIR=C:\\nxcheck\\$d"; check "$own/nx.exe" "$own"; kept оновлення
        remove "$own"; kept видалення
        say "чужі lib і tools у $own - цілі"
    done
    # і знову звичайно - далі перевіряється вікно IDE
    setup; check "$app/nx.exe" "$app"
    ;;
linux-*)
    if [ "$rid" = linux-x64 ]; then
        curl -fsSL -o "$w/old.deb" "$old/Nx-linux-x64.deb"
        sudo dpkg -i "$w/old.deb" >/dev/null || sudo apt-get install -fy >/dev/null
        nx --version
    fi
    sudo apt-get install -y "$(cd "$(dirname "$f")" && pwd)/$(basename "$f")" | tail -2
    hash -r; check nx /opt/nyx
    [ ! -e /opt/nyx/Nx ] || { echo "лишився Nx від 1.x"; exit 1; }
    grep '^Exec=/opt/nyx/nx ide$' /usr/share/applications/nyxilum-node-ide.desktop
    sudo apt-get remove -y nyx >/dev/null
    [ ! -e /opt/nyx ] && [ ! -e /usr/bin/nx ] || { echo "після видалення щось лишилось"; ls -R /opt/nyx | head; exit 1; }
    ;;
osx-*)
    curl -fsSL -o "$w/old.pkg" "$old/Nx-$rid.pkg"
    sudo installer -pkg "$w/old.pkg" -target / >/dev/null
    /usr/local/bin/nx --version
    sudo installer -pkg "$f" -target / >/dev/null
    check /usr/local/bin/nx /usr/local/nyx
    ls /usr/local/nyx
    # ще раз тим самим пакетом - як «перевстановити»
    sudo installer -pkg "$f" -target / >/dev/null
    check /usr/local/bin/nx /usr/local/nyx
    ;;
esac
say "інсталятор $rid - OK"

#!/usr/bin/env bash
# Пакет .pkg для macOS (запускається на macOS-раннері, потрібен pkgbuild).
#   bash installer/build-pkg.sh <dist/nx-osx-arm64> <версія> <вихідний.pkg>
# Кладе все в /usr/local/nyx, команду nx - у /usr/local/bin.
set -euo pipefail
umask 022
src="$1"; ver="$2"; out="$3"
work="$(mktemp -d)"
root="$work/root"
mkdir -p "$root/usr/local/nyx" "$root/usr/local/bin"
cp -R "$src"/. "$root/usr/local/nyx/"
chmod 755 "$root/usr/local/nyx/nx"
ln -s /usr/local/nyx/nx "$root/usr/local/bin/nx"
# Стара версія прибирається до розпакування: у 1.x файл звався Nx, а на звичайному диску macOS це той самий файл, що
# й nx, - і перезапис підписаного Mach-O на місці дає «Killed: 9». $3 - диск, куди ставлять
mkdir -p "$work/scripts"
cat > "$work/scripts/preinstall" <<'PRE'
#!/bin/bash
vol="${3%/}"
rm -rf "$vol/usr/local/nyx"
exit 0
PRE
chmod 755 "$work/scripts/preinstall"
pkgbuild --root "$root" --scripts "$work/scripts" --identifier io.github.faneraiy14.nyx --version "$ver" --install-location / "$out"
rm -rf "$work"
echo "Готово: $out"

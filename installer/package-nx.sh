#!/usr/bin/env bash
# Архів НОВОГО nx (v2+, без .NET; release-v2.yml). Той самий скрипт - у CI і локально.
#   bash installer/package-nx.sh RID NX_BINARY TOOLS_DIR NYXILUMLANG NYXILUMNODE OUT_DIR NYXILUMIDE
#     RID         linux-x64 | linux-arm64 | win-x64 | osx-arm64 | osx-x64
#     NX_BINARY   зібраний nx (nxhost-nx або nxhost: nx-next / nx-next.exe) - в архіві стає nx / nx.exe
#     TOOLS_DIR   тека з tools/build_tools.sh (порожньо - лише update-self.nx; зараз інструменти мають усі RID)
# Вихід: OUT_DIR/nx-RID.tar.gz (Windows - nx-win-x64.zip) + .sha256 і OUT_DIR/nx-RID/ (розпакований вміст).
# Вміст: nx, tools/ (format/lint/check/REPL/install/compile-native/update-self), lib/ (стандартна
# бібліотека .nx), ide/ (Nx IDE - nx ide), install-nx.sh|ps1, README, GUIDE, LICENSE.
# Цю саму теку OUT_DIR/nx-RID беруть інсталятори (nyx.iss, build-deb.sh, build-pkg.sh).
set -euo pipefail
rid="$1"; bin="$2"; tools="$3"; lang="$4"; node="$5"; out="$6"; ide="$7"
win=""; [[ "$rid" == win-* ]] && win=1
dir="$out/nx-$rid"
rm -rf "$dir"; mkdir -p "$dir/tools"
if [ -n "$win" ]; then cp "$bin" "$dir/nx.exe"; else cp "$bin" "$dir/nx"; chmod +x "$dir/nx"; fi
if [ -n "$tools" ]; then cp -R "$tools"/. "$dir/tools/"; fi
# артефакти GitHub Actions не зберігають біт виконуваності - інструменти (nxc, nxfmt...) повертаємо
if [ -z "$win" ]; then find "$dir/tools" -maxdepth 1 -type f ! -name '*.nx' -exec chmod +x {} +; fi
cp "$lang/tools/update-self.nx" "$dir/tools/"
cp -R "$lang/lib" "$dir/lib"
# Nx IDE; номер у «Налаштування › Оновлення» - від nx, з яким вона йде (у клоні - "dev")
mkdir -p "$dir/ide"
cp -R "$ide/src" "$ide/examples" "$ide/extensions" "$ide/assets" "$ide/README.md" "$ide/ПОСІБНИК.md" "$ide/LICENSE" "$dir/ide/"
rm -rf "$dir/ide/examples/.gen"
ver="${NX_PACKAGE_VERSION:-dev}"
printf '// Версія Nx IDE: ця збірка - разом із nx (NyxilumNode/installer/package-nx.sh).\nvar IDE_VERSION = "%s"\n' "$ver" > "$dir/ide/src/version.nx"
# довідник - із самої мови (того самого коміту, що й nx)
cp "$node/README.md" "$node/README.uk.md" "$lang/GUIDE.md" "$lang/GUIDE.uk.md" "$node/LICENSE" "$dir/"
if [ -n "$win" ]; then cp "$node/install-nx.ps1" "$dir/"; else cp "$node/install-nx.sh" "$dir/"; chmod +x "$dir/install-nx.sh"; fi
if [ -n "$win" ]; then
    # zip без зовнішніх програм: на windows-latest є pwsh (Compress-Archive), локально - python3/zip
    if command -v pwsh >/dev/null 2>&1; then
        # Git Bash на Windows: шляхи /d/a/... pwsh не розуміє - переводимо в D:\a\...
        wd="$dir"; wo="$out"
        if command -v cygpath >/dev/null 2>&1; then wd=$(cygpath -w "$dir"); wo=$(cygpath -w "$out"); fi
        pwsh -NoProfile -Command "Compress-Archive -Path '$wd\*' -DestinationPath '$wo\nx-$rid.zip' -Force"
    else
        (cd "$dir" && zip -qr "$out/nx-$rid.zip" .)
    fi
    arc="nx-$rid.zip"
else
    tar -czf "$out/nx-$rid.tar.gz" -C "$dir" .
    arc="nx-$rid.tar.gz"
fi
# контрольна сума поруч (nx update-self і install.sh --beta звіряють архів з нею)
if command -v sha256sum >/dev/null 2>&1; then (cd "$out" && sha256sum "$arc" > "$arc.sha256")
else (cd "$out" && shasum -a 256 "$arc" > "$arc.sha256"); fi
echo "$out/$arc"

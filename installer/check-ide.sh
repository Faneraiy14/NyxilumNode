#!/usr/bin/env bash
# Власні тести Nx IDE на тому, що піде в архів: nx і ide/ - з теки package-nx.sh, тести й tools/ - з клону NyxilumIDE.
#   bash installer/check-ide.sh <dist/nx-RID> <клон NyxilumIDE>
# Без вікна (NX_HEADLESS), налаштування - у тимчасовій теці.
set -euo pipefail
dir="$(cd "$1" && pwd)"; ide="$(cd "$2" && pwd)"
w="$(mktemp -d)"; trap 'rm -rf "$w"' EXIT
nx="$dir/nx"; [ -f "$dir/nx.exe" ] && nx="$dir/nx.exe"
cp -R "$dir/ide" "$w/ide"; cp -R "$ide/tests" "$ide/tools" "$w/ide/"     # tools/make_examples.nx - для test_code_to_blocks
# на macOS нема timeout
if ! command -v timeout >/dev/null 2>&1; then
    mkdir -p "$w/bin"; printf '#!/bin/bash\nexec perl -e '"'"'alarm shift; exec @ARGV or die'"'"' "$@"\n' > "$w/bin/timeout"; chmod +x "$w/bin/timeout"
    export PATH="$w/bin:$PATH"
fi
NX="$nx" bash "$w/ide/tests/run_all.sh"

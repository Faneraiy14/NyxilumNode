cd ide
"$NX" tests/title.nx
for i in 1 2 3 4; do
  TMP="$(cygpath -ml "$(mktemp -d)")"; mkdir -p "$TMP/c" "$TMP/s"
  echo "=== $i"; NYX_IDE_CONFIG="$TMP/c/s.json" timeout 60 "$NX" tests/scenario_terminal.nx "$TMP/p" "$TMP/s" 2>&1 | tail -3
done
echo "КІНЕЦЬ ПРОБИ"

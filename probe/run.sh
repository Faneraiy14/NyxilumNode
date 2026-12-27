cd ide; TMP="$(cygpath -ml "$(mktemp -d)")"; mkdir -p "$TMP/c" "$TMP/s"
NYX_IDE_CONFIG="$TMP/c/s.json" timeout 100 "$NX" tests/term_probe.nx "$TMP/p" "$TMP/s"; echo "код $?"

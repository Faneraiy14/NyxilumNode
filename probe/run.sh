cd ide
python - <<'P'
p='tests/scenario_terminal.nx'; s=open(p,encoding='utf-8').read()
a='''    while (timeMs() - t0 < 5000 && !app.term.ready) { ideStep(20) }
    run("echo знову", 3000)
'''
assert s.count(a)==1
s=s.replace(a,'''    var last = ""
    while (timeMs() - t0 < 5000 && !app.term.ready) { ideStep(20); last = pr("старт", t0, last) }
    typeText("echo знову")
    key("Enter", false, false)
    var t9 = timeMs()
    while (timeMs() - t9 < 4000) { ideStep(20); last = pr("echo", t9, last) }
''')
s+='''
func pr(name, t0, last) {
    var t = app.term
    var now = "ready " + toString(t.ready) + " integ " + toString(t.integrated) + " run " + toString(t.running) + " pty " + toString(t.pty != null) + " len " + toString(len(termText(t)))
    if (now != last) { print(name + " +" + toString(timeMs() - t0) + ": " + now) }
    return now
}
'''
open('tests/scen2.nx','w',encoding='utf-8',newline='').write(s)
P
for i in 1 2 3 4 5 6; do
  TMP="$(cygpath -ml "$(mktemp -d)")"; mkdir -p "$TMP/c" "$TMP/s"
  echo "=== $i"; NYX_IDE_CONFIG="$TMP/c/s.json" timeout 60 "$NX" tests/scen2.nx "$TMP/p" "$TMP/s" 2>&1 | grep -A60 'exit закриває'
done
